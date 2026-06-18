%% ICA.m
% Imperialist Competitive Algorithm (ICA) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerdekine benzer þekilde düzenlenmiþtir.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) ICA Parametreleri
popSize      = 23;    % Toplam ülke (country) sayýsý
numImperialists = 5;  % Baþlangýçta kaç tane "imperialist" (imparator) seçilecek
maxIter      = 1000;   % Maksimum iterasyon
beta         = 2;     % Assimilation parametresi (bazý ICA versiyonlarýnda)
revolutionRate = 0.1; % Devrim (revolution) olasýlýðý
zeta         = 0.05;  % "Colonies cost multiplier" (iktidar hesaplamasý için)
epsilon      = 1e-12; % Küçük sabit

%% 3) ICA'yý Çalýþtýr
[fOPT, xOPT, bestHistory] = icaAlgorithmSharpe(data, popSize, numImperialists, ...
    maxIter, beta, revolutionRate, zeta, epsilon);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe minimize edildiði için tekrar - iþareti ile geri çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Imperialist Competitive Algorithm (ICA) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_ICA.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covICA = evalin('base','covMatrixICA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixICA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covICA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixICA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%     Aþaðýda yerel (local) icaAlgorithmSharpe fonksiyonu tanýmlý         %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = icaAlgorithmSharpe(data, popSize, numImperialists, ...
    maxIter, beta, revolutionRate, zeta, epsilon)

    [n, d] = size(data);
    mu = mean(data);          % Ortalama getiriler
    S  = cov(data);           % Kovaryans matrisi
    rf = 0.00;                % Risksiz faiz oraný
    assignin('base','covMatrixICA', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (Negatif Sharpe)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu (Ülkeler)
    countries = zeros(popSize, d);
    cost      = zeros(popSize, 1);

    for i = 1:popSize
        wRand = rand(1,d);
        wRand(wRand<0) = 0;
        wRand = wRand / sum(wRand);
        countries(i,:) = wRand;
        cost(i) = objfun(wRand);
    end

    % Sýralayýp en iyi "numImperialist" ülkeyi imparator seç
    [sortedCost, sortedIdx] = sort(cost, 'ascend');
    sortedCountries = countries(sortedIdx, :);

    imperialists = sortedCountries(1:numImperialists, :);
    imperialistsCost = sortedCost(1:numImperialists);

    % Koloniler
    colonies     = sortedCountries(numImperialists+1:end, :);
    coloniesCost = sortedCost(numImperialists+1:end);

    % 1b) Kolonileri imparatorlara paylaþtýrma
    totalPowerImperialist = sum(1./(1 + imperialistsCost));  
    % Basit güç ölçütü: 1/(1+cost)
    nColonies = size(colonies,1);

    empireStruct = cell(numImperialists,1);
    for k = 1:numImperialists
        empireStruct{k}.imperialist    = imperialists(k,:);
        empireStruct{k}.imperialistCost= imperialistsCost(k);
        empireStruct{k}.colonies       = [];
        empireStruct{k}.coloniesCost   = [];
    end

    for iCol = 1:nColonies
        % Rulet tekerleði ile atama
        powerProb = (1./(1+imperialistsCost)) / totalPowerImperialist;
        idxEmpire = rouletteWheelSelection(powerProb);
        empireStruct{idxEmpire}.colonies = [empireStruct{idxEmpire}.colonies; colonies(iCol,:)];
        empireStruct{idxEmpire}.coloniesCost = [empireStruct{idxEmpire}.coloniesCost; coloniesCost(iCol)];
    end

    % En iyi global
    bestVal = imperialistsCost(1);
    bestSol = imperialists(1,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) ICA Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Kolonilerin asimilasyonu (Assimilation)
        empireStruct = assimilation(empireStruct, beta, objfun);

        % 2b) Devrim (Revolution)
        empireStruct = revolution(empireStruct, revolutionRate, d, objfun);

        % 2c) Koloni - Ýmparator karþýlaþtýrmasý
        empireStruct = checkImperialist(empireStruct);

        % 2d) Her imparatorluk güç hesabý
        empireStruct = updateEmpireTotalCost(empireStruct, zeta);

        % 2e) Ýmparatorluklar arasý rekabet (en zayýf imparatorluk çökebilir)
        empireStruct = imperialisticCompetition(empireStruct);

        % 2f) En iyi çözüme bak
        [empireStruct, bestVal, bestSol] = getBestEmpire(empireStruct, bestVal, bestSol);

        bestHistory(iter) = bestVal;

        % Eðer tek imparator kaldýysa durdurma alternatifi
        aliveEmpires = sum(~cellfun(@isempty, empireStruct));
        if aliveEmpires == 1
            % Tüm koloniler tek imparatorun altýndadýr
            break;
        end
    end

    fOPT = bestVal;  
    xOPT = bestSol;
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                          Yardýmcý Fonksiyonlar                          %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function empireStruct = assimilation(empireStruct, beta, objfun)
% Koloniler, imparator konumuna doðru hareket ettirilir
% Basit: newColony = colony + U(0, beta)* (imperialist - colony)
    nEmpire = numel(empireStruct);
    for e = 1:nEmpire
        if isempty(empireStruct{e}), continue; end
        imp = empireStruct{e}.imperialist;
        nCol = size(empireStruct{e}.colonies,1);
        for c = 1:nCol
            colony = empireStruct{e}.colonies(c,:);
            randStep = rand*beta;
            newCol = colony + randStep*(imp - colony);

            % short-selling kýsýtý
            newCol(newCol<0) = 0;
            s = sum(newCol);
            if s==0, newCol = rand(size(newCol)); end
            newCol = newCol/sum(newCol);

            newCost = objfun(newCol);
            if newCost < empireStruct{e}.coloniesCost(c)
                empireStruct{e}.colonies(c,:) = newCol;
                empireStruct{e}.coloniesCost(c) = newCost;
            end
        end
    end
end

function empireStruct = revolution(empireStruct, revolutionRate, d, objfun)
% Bazý koloniler rastgele (devrim) ile konum deðiþtirsin
    nEmpire = numel(empireStruct);
    for e = 1:nEmpire
        if isempty(empireStruct{e}), continue; end
        nCol = size(empireStruct{e}.colonies,1);
        if nCol>0
            for c = 1:nCol
                if rand < revolutionRate
                    % Rastgele bir portfolio
                    newCol = rand(1,d);
                    newCol(newCol<0) = 0;
                    newCol = newCol / sum(newCol);
                    newCost = objfun(newCol);

                    empireStruct{e}.colonies(c,:) = newCol;
                    empireStruct{e}.coloniesCost(c) = newCost;
                end
            end
        end

        % Ayrýca imparator da devrime uðrayabilir
        if rand < revolutionRate
            newImp = rand(1,d);
            newImp(newImp<0) = 0;
            newImp = newImp / sum(newImp);
            newImpCost = objfun(newImp);

            if newImpCost < empireStruct{e}.imperialistCost
                empireStruct{e}.imperialist = newImp;
                empireStruct{e}.imperialistCost = newImpCost;
            end
        end
    end
end

function empireStruct = checkImperialist(empireStruct)
% Eðer bir koloni imparatorundan daha iyi ise, koloni-imparator yeri deðiþir
    nEmpire = numel(empireStruct);
    for e = 1:nEmpire
        if isempty(empireStruct{e}), continue; end
        imp = empireStruct{e}.imperialist;
        impCost = empireStruct{e}.imperialistCost;

        nCol = size(empireStruct{e}.colonies,1);
        for c = 1:nCol
            colCost = empireStruct{e}.coloniesCost(c);
            if colCost < impCost
                % swap
                col = empireStruct{e}.colonies(c,:);
                empireStruct{e}.colonies(c,:) = imp;
                empireStruct{e}.coloniesCost(c) = impCost;

                empireStruct{e}.imperialist = col;
                empireStruct{e}.imperialistCost = colCost;

                imp = col;
                impCost = colCost;
            end
        end
    end
end

function empireStruct = updateEmpireTotalCost(empireStruct, zeta)
% Her imparatorluk gücü = imparator cost + zeta * mean koloniler cost
    nEmpire = numel(empireStruct);
    for e = 1:nEmpire
        if isempty(empireStruct{e}), continue; end
        cImp = empireStruct{e}.imperialistCost;
        if ~isempty(empireStruct{e}.coloniesCost)
            cCols = empireStruct{e}.coloniesCost;
            empireStruct{e}.totalCost = cImp + zeta*mean(cCols);
        else
            empireStruct{e}.totalCost = cImp;  
        end
    end
end

function empireStruct = imperialisticCompetition(empireStruct)
% En zayýf imparatorluk yýkýlabilir, kolonileri diðer imparatorluklara devredilir
    % 1) Boþ olanlarý at
    aliveIndex = ~cellfun(@isempty, empireStruct);
    empireStruct = empireStruct(aliveIndex);

    if numel(empireStruct)<=1, return; end

    % 2) totalCost -> Kötü olanlar -> Rekabet
    totalCosts = arrayfun(@(e) empireStruct{e}.totalCost, 1:numel(empireStruct));
    if any(isnan(totalCosts)), return; end % koruyucu

    [worstVal, worstIdx] = max(totalCosts);
    [bestVal, bestIdx]   = min(totalCosts);

    if worstVal == bestVal
        return; % Hepsi eþitse yýkma yok
    end

    % Probability of empire e being victorious ~ 1/totalCost
    invCost = 1./(1+ totalCosts);
    prob    = invCost / sum(invCost);
    % Kolonileri alacaðýz => but let's see "worst empire" colonileri
    wEmpire = empireStruct{worstIdx};
    nColW = size(wEmpire.colonies,1);
    if nColW>0
        for iCol = 1:nColW
            newOwner = rouletteWheelSelection(prob);
            while newOwner == worstIdx
                newOwner = rouletteWheelSelection(prob);
            end
            newC = wEmpire.colonies(iCol,:);
            newCcost = wEmpire.coloniesCost(iCol);

            empireStruct{newOwner}.colonies = [empireStruct{newOwner}.colonies; newC];
            empireStruct{newOwner}.coloniesCost = [empireStruct{newOwner}.coloniesCost; newCcost];
        end
    end

    % worst empire yok ediliyor
    empireStruct{worstIdx} = [];
    aliveIndex2 = ~cellfun(@isempty, empireStruct);
    empireStruct = empireStruct(aliveIndex2);
end

function [empireStruct, bestVal, bestSol] = getBestEmpire(empireStruct, bestVal, bestSol)
    % Return global best from all empires
    nEmpire = numel(empireStruct);
    for e = 1:nEmpire
        if isempty(empireStruct{e}), continue; end
        if empireStruct{e}.imperialistCost < bestVal
            bestVal = empireStruct{e}.imperialistCost;
            bestSol = empireStruct{e}.imperialist;
        end
    end
end

function idx = rouletteWheelSelection(prob)
    c = cumsum(prob);
    r = rand;
    idx = find(r <= c, 1, 'first');
end
