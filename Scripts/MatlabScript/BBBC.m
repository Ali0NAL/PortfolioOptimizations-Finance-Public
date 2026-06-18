%% BBBC.m
% Big Bang - Big Crunch (BB-BC) algoritmasý ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerle benzer þekilde tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V8';
filename = 'Data/MatlabData/1v8/1v8DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) BB-BC Parametreleri
popSize = 23;      % Popülasyon boyutu (Big Bang aþamasýnda oluþturulacak yeni birey sayýsý)
maxIter = 1000;     % Maksimum iterasyon
shrinkRate = 0.99; % Big Crunch sonrasý yeni uzay daraltma oraný (isteðe göre ayarlanabilir)

%% 3) BB-BC'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = bbbcAlgorithmSharpe(data, popSize, maxIter, shrinkRate);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe minimize edildiði için tekrar negatif alarak gösteriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('BB-BC Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_BBBC.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

% Kovaryans matrisini kaydet (covMatrixBBBC)
covBBBC = evalin('base','covMatrixBBBC');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixBBBC", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covBBBC, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixBBBC), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   Aþaðýda yerel (local) bbbcAlgorithmSharpe fonksiyonu tanýmlanmýþtýr.  %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = bbbcAlgorithmSharpe(data, popSize, maxIter, shrinkRate)

    [n, d] = size(data);
    mu = mean(data);       % Ortalama getiriler
    S  = cov(data);        % Kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný (örnek: 0)
    assignin('base','covMatrixBBBC', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Big Bang: Rastgele baþlangýç popülasyonu oluþturma
    pop = zeros(popSize, d);
    fitness = zeros(popSize,1);
    for i = 1:popSize
        wRand = rand(1,d);
        wRand = wRand / sum(wRand);
        pop(i,:) = wRand;
        fitness(i) = objfun(wRand);
    end

    % En iyi bireyi bul
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    % Arama uzayý için [minX, maxX] benzeri limitler
    % BB-BC'de genellikle problem uzayýna göre min/max verilir.
    % Bu örnekte [0,1] aralýðý ile short-selling kýsýtý zaten var,
    % ama yine de "daraltma" mantýðý için ek bir parametre oluþturabiliriz:
    lowerBound = zeros(1,d);
    upperBound = ones(1,d);

    %% 2) BB-BC Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Big Crunch (Konsantrasyon) -> Kütle merkezi hesaplama
        % Bazen en iyi bireyi "çekirdek" olarak alabiliriz veya
        % fitness aðýrlýklý ortalama ile kütle merkezi (Center of Mass) hesaplanýr.
        % Burada basitçe "en iyi" = center
        center = bestSol;   % "best solution" -> Big Crunch konumu

        % 2b) Big Bang -> yeni popülasyon oluþtur
        newPop = zeros(popSize, d);
        newFitness = zeros(popSize,1);
        for i = 1:popSize

            % Rastgele komþu: center ± shrinkRate*(random*(upper-lower)/2)
            % Klasik form: "center + (something)*randn()" veya "center + scale*(rand - 0.5)"
            % Biz basit bir yaklaþým kullanalým:
            randVec = (rand(1,d) - 0.5) * 2;   % [-1, 1]
            scale = shrinkRate ^ iter;        % her iterasyonda daralýyor
            candidate = center + scale .* randVec .* (upperBound - lowerBound);

            % Aralýðýn dýþýna çýkmayý önle (0,1 clamp) + short-selling yok
            candidate(candidate<0) = 0;
            candidate(candidate>1) = 1;
            s = sum(candidate);
            if s == 0
                candidate = rand(1,d);
            end
            candidate = candidate / sum(candidate);

            newPop(i,:) = candidate;
            newFitness(i) = objfun(candidate);
        end

        % 2c) En iyi birey bulun
        [currBestVal, currBestIdx] = min(newFitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = newPop(currBestIdx,:);
        end

        % 2d) Popülasyon ve fitness güncelle
        pop = newPop;
        fitness = newFitness;

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % Negatif Sharpe
    xOPT = bestSol;  % En iyi çözüm

end
