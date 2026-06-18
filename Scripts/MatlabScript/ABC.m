%% ABC.m
% Artificial Bee Colony (ABC) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri deðiþmeden kalmýþtýr.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V23';
filename = 'Data/MatlabData/1v23/1v23DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) ABC Parametreleri
popSize    = 23;    % Popülasyon boyutu (iþçi + gözlemci arýlar)
limit      = 100;   % "scout bee" limit parametresi
maxIter    = 1000;  % Maksimum iterasyon sayýsý

%% 3) ABC'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = abcAlgorithmSharpe(data, popSize, limit, maxIter);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif iþaretle minimize ettiðimiz için geri çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5); % Negatif iþaretle düzeltilmiþ
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('ABC Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
% Kovaryans matrisinin kaydý için, abcAlgorithm içinde "assignin" ile base workspace'e attýk.

% Kaydedilecek Excel dosyasý
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_ABC.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

% 6a) xOPT'yi kaydet
startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

% 6b) Kovaryans matrisini kaydet (covMatrixABC)
covABC = evalin('base','covMatrixABC');  % base workspace'ten çek

startRow = startRow + size(xOPT,1) + 2;  % xOPT tablosunun altýna yazmak
writematrix("covMatrixABC", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covABC, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixABC), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%             Aþaðýda yerel (local) abcAlgorithm fonksiyonu               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = abcAlgorithmSharpe(data, popSize, limit, maxIter)
    % data    : n x d veri (varlýk gözlemleri)
    % popSize : Koloni popülasyonu
    % limit   : "scout bee" limit parametresi
    % maxIter : Maksimum iterasyon

    [n, d] = size(data);
    mu = mean(data);       % ortalama getiriler
    S  = cov(data);        % kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný (%0 olarak varsayýldý. Veri setinde iþlendi)
    assignin('base','covMatrixABC', S);  % Workspace'e at (Excel'e kaydetmek için)

    % Amaç Fonksiyonu: Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));  % Negatif iþaretle minimize

    %% Rastgele baþlangýç popülasyonu
    pop     = rand(popSize, d);
    fitness = zeros(popSize,1);
    for i = 1:popSize
        pop(i,:) = pop(i,:) / sum(pop(i,:));  % normalize
        fitness(i) = objfun(pop(i,:));
    end

    % "trial" sayacý (iyileþmeyen çözümlerin sayýsý)
    trial = zeros(popSize,1);

    % En iyi çözüm kaydý
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% ABC Ana Döngüsü
    for iter = 2:maxIter

        % === 1) Employed Bees Fazý ===
        for i = 1:popSize
            k = randi([1 popSize]);
            while k == i
                k = randi([1 popSize]);
            end
            paramIndex = randi([1 d]);
            phi = rand*2 - 1;  % [-1,1] arasý

            newSol = pop(i,:);
            newSol(paramIndex) = pop(i,paramIndex) + phi*(pop(i,paramIndex) - pop(k,paramIndex));

            % Negatifleri sýfýrla, normalize et
            newSol(newSol<0) = 0;
            s = sum(newSol);
            if s==0, newSol = rand(1,d); end
            newSol = newSol / sum(newSol);

            newFit = objfun(newSol);
            if newFit < fitness(i)
                pop(i,:) = newSol;
                fitness(i) = newFit;
                trial(i) = 0;
            else
                trial(i) = trial(i)+1;
            end
        end

        % === 2) Onlooker Bees Fazý ===
        % Probability (p) = 1/(1+fitness) [iyi çözümlere daha çok þans]
        F = 1./(1+fitness);
        p = F / sum(F);

        for t = 1:popSize
            i = rouletteWheelSelection(p);
            k = randi([1 popSize]);
            while k == i
                k = randi([1 popSize]);
            end
            paramIndex = randi([1 d]);
            phi = rand*2 - 1;

            newSol = pop(i,:);
            newSol(paramIndex) = pop(i,paramIndex) + phi*(pop(i,paramIndex) - pop(k,paramIndex));

            newSol(newSol<0) = 0;
            s = sum(newSol);
            if s==0, newSol = rand(1,d); end
            newSol = newSol / sum(newSol);

            newFit = objfun(newSol);
            if newFit < fitness(i)
                pop(i,:) = newSol;
                fitness(i) = newFit;
                trial(i) = 0;
            else
                trial(i) = trial(i)+1;
            end
        end

        % === 3) Scout Bees Fazý ===
        for i = 1:popSize
            if trial(i) > limit
                pop(i,:) = rand(1,d);
                pop(i,:) = pop(i,:) / sum(pop(i,:));
                fitness(i) = objfun(pop(i,:));
                trial(i) = 0;
            end
        end

        % En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % en düþük deðer (negatif Sharpe oraný)
    xOPT = bestSol;  % en iyi çözüm

end

%% Yardýmcý Fonksiyon: Rulet Tekerleði Seçimi
function idx = rouletteWheelSelection(prob)
    c = cumsum(prob);
    r = rand;
    idx = find(r <= c, 1, 'first');
end
