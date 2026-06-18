%% BBO.m
% Biogeography-Based Optimization (BBO) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki kodlardakiyle ayný mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V14';
filename = 'Data/MatlabData/1v14/1v14DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) BBO Parametreleri
popSize    = 23;     % Popülasyon boyutu (BBO'daki "habitat" sayýsý)
maxIter    = 1000;   % Maksimum iterasyon sayýsý
I_max      = 23;      % Maksimum immigration rate
E_max      = 23;      % Maksimum emigration rate
pMutation  = 0.01;   % Mutasyon olasýlýðý

%% 3) BBO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = bboAlgorithmSharpe(data, popSize, I_max, E_max, pMutation, maxIter);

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
title('BBO Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
% Kovaryans matrisinin kaydý için, bboAlgorithmSharpe içinde "assignin" ile base workspace'e attýk.

% Kaydedilecek Excel dosyasý
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_BBO.xlsx';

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

% 6b) Kovaryans matrisini kaydet (covMatrixBBO)
covBBO = evalin('base','covMatrixBBO');  % base workspace'ten çek

startRow = startRow + size(xOPT,1) + 2;  % xOPT tablosunun altýna yazmak
writematrix("covMatrixBBO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covBBO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixBBO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%          Aþaðýda yerel (local) bboAlgorithmSharpe fonksiyonu           %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = bboAlgorithmSharpe(data, popSize, I_max, E_max, pMutation, maxIter)
    % data      : n x d veri (varlýk gözlemleri)
    % popSize   : BBO popülasyon boyutu (habitat sayýsý)
    % I_max     : Maksimum immigration rate
    % E_max     : Maksimum emigration rate
    % pMutation : Mutasyon olasýlýðý
    % maxIter   : Maksimum iterasyon

    [n, d] = size(data);
    mu = mean(data);       % ortalama getiriler
    S  = cov(data);        % kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný (bu örnekte 0)
    assignin('base','covMatrixBBO', S);  % Workspace'e at (Excel'e kaydetmek için)

    % Amaç Fonksiyonu: Sharpe Oraný (negatif olarak)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Rastgele baþlangýç popülasyonu (habitatlar)
    pop = rand(popSize, d);
    for i = 1:popSize
        pop(i,:) = pop(i,:) / sum(pop(i,:));  % normalize (short-selling yok)
    end

    % Her habitatýn fitness'ý
    fitness = zeros(popSize,1);
    for i = 1:popSize
        fitness(i) = objfun(pop(i,:));
    end

    % En iyi çözüm kaydý
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) BBO Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Habitatlarý (popülasyonu) fitness'a göre sýrala
        [sortedFit, sortIdx] = sort(fitness, 'ascend'); % küçük fitness = iyi
        sortedPop = pop(sortIdx,:);

        % 2b) Her habitatýn "habitat suitability" sýrasýna göre göç oranlarý
        %     (basit lineer yaklaþým: en iyi habitat -> en az immigration, en kötü habitat -> en fazla immigration)
        % Immigration/emigration rate (lambda_i, mu_i) genelde:
        % lambda_i = I_max * (1 - (i-1)/(popSize-1))
        % mu_i     = E_max * ((i-1)/(popSize-1))
        % (i en iyi = 1, en kötü = popSize)
        I_rates = zeros(popSize,1);
        E_rates = zeros(popSize,1);
        for i = 1:popSize
            I_rates(i) = I_max * (1 - (i-1)/(popSize-1));  % immigration rate
            E_rates(i) = E_max * ((i-1)/(popSize-1));      % emigration rate
        end

        % 2c) Yeni popülasyonu saklamak için
        newPop = sortedPop;  

        % 2d) Göç (Migration) aþamasý
        for i = 1:popSize
            % Immigration rate (I_rates(i)) kadar ihtimalle diðer habitatlardan göç alýr
            lambda_i = I_rates(i);

            % Rastgele seçilen parametrelerde, diðer habitatlarýn (mu_j) etkisi
            for paramIdx = 1:d
                if rand < lambda_i
                    % Emigration yapacak bir habitat j seç (j != i)
                    j = randi(popSize);
                    while j == i
                        j = randi(popSize);
                    end
                    % Emigration oraný mu_j (daha iyi/kötü habitat farký)
                    % j -> i'ye göç
                    if rand < E_rates(j)
                        newPop(i,paramIdx) = sortedPop(j,paramIdx);
                    end
                end
            end
        end

        % 2e) Mutasyon aþamasý
        for i = 1:popSize
            for paramIdx = 1:d
                if rand < pMutation
                    newPop(i,paramIdx) = rand;  % rastgele deðer
                end
            end
        end

        % 2f) Short-selling kýsýtý (negatifleri sýfýrla, normalize)
        for i = 1:popSize
            candidate = newPop(i,:);
            candidate(candidate < 0) = 0;
            s = sum(candidate);
            if s == 0
                candidate = rand(1,d);
            end
            candidate = candidate / sum(candidate);
            newPop(i,:) = candidate;
        end

        % 2g) Yeni popülasyonun fitness'ýný hesapla
        newFitness = zeros(popSize,1);
        for i = 1:popSize
            newFitness(i) = objfun(newPop(i,:));
        end

        % 2h) Elitizm: Ýyileþme saðlanmýþsa güncelle (opsiyonel yaklaþým)
        % Burada isterseniz "elit sayýsý" kadar en iyi habitatý doðrudan taþýyabilirsiniz.
        % Biz en basit þekilde tüm pop = newPop yapalým.
        pop = newPop;
        fitness = newFitness;

        % 2i) En iyi çözümü güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    % 3) En iyi sonucu döndür
    fOPT = bestVal;  % en düþük deðer (negatif Sharpe)
    xOPT = bestSol;  % en iyi çözüm

end
