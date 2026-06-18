%% CBO.m
% Colliding Bodies Optimization (CBO) ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma/yazma iþlemleri, önceki örneklerle benzer þekilde yapýlandýrýlmýþtýr.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) CBO Parametreleri
popSize = 23;       % Popülasyon (birey / "body") sayýsý
maxIter = 1000;      % Maksimum iterasyon sayýsý
inertiaCoefficient = 0.9;  % Çarpýþma sonrasý konumu belirlerken kullanýlan atalet benzeri katsayý

%% 3) CBO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = cboAlgorithmSharpe(data, popSize, maxIter, inertiaCoefficient);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için Sharpe = -fOPT
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Colliding Bodies Optimization (CBO) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/SON/DataEmergingOutput_CBO.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covCBO = evalin('base','covMatrixCBO');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixCBO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covCBO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixCBO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%         Aþaðýda yerel (local) cboAlgorithmSharpe fonksiyonu            %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = cboAlgorithmSharpe(data, popSize, maxIter, inertiaCoefficient)
    [n, d] = size(data);
    mu = mean(data);        % Ortalama getiriler
    S  = cov(data);         % Kovaryans matrisi
    rf = 0.00;              % Risksiz faiz (örnekte 0)
    assignin('base','covMatrixCBO', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu (bireyler "body" olarak adlandýrýlýr)
    X = zeros(popSize, d);   % Konumlar
    fitness = zeros(popSize,1);

    for i = 1:popSize
        xi = rand(1,d);
        xi = xi / sum(xi);  % normalize
        X(i,:) = xi;
        fitness(i) = objfun(xi);
    end

    % En iyi çözümler
    [bestVal, bestIdx] = min(fitness);
    bestSol = X(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) CBO Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Bireyleri fitness'a göre sýrala (küçük => iyi)
        [sortedFit, sortIdx] = sort(fitness, 'ascend');
        sortedX = X(sortIdx,:);
        
        % 2b) Kütle hesaplama (CBO literatüründe genelde "M = 1 / (1 + fit)") vb.
        % Minimization => daha küçük fit => daha büyük kütle
        M = zeros(popSize,1);
        for i = 1:popSize
            M(i) = 1 / (1 + sortedFit(i));
        end
        % Normalizasyon
        M = M / sum(M);

        % 2c) Ýkili çarpýþmalar (Body 1 en aðýr, Body 2 en hafif þeklinde ortada buluþma)
        newX = sortedX;  % çarpýþma sonrasý yeni konumlarý tutmak için
        halfPop = floor(popSize/2);
        for pairIdx = 1:halfPop

            i_heavy = pairIdx;               % en iyi yarýda
            i_light = popSize - pairIdx + 1; % en kötü yarýda

            heavyPos = sortedX(i_heavy,:);
            lightPos = sortedX(i_light,:);
            heavyMass = M(i_heavy);
            lightMass = M(i_light);

            % 2c-i) Çarpýþma sonrasý aðýr cisim konumu
            % Basit formüllerden biri (örnek CBO formu):
            % X_heavy' = heavyPos - rand*( (lightMass/(heavyMass+lightMass)) * (heavyPos - lightPos) )
            % inertiaCoefficient ile birleþtirilebilir:
            alphaRand = rand;  % [0,1]
            newHeavyPos = heavyPos ...
                - inertiaCoefficient * alphaRand * ((lightMass/(heavyMass + lightMass)) .* (heavyPos - lightPos));

            % short-selling yok => negatifleri 0, normalize
            newHeavyPos(newHeavyPos<0) = 0;
            sH = sum(newHeavyPos);
            if sH == 0
                newHeavyPos = rand(1,d);
            end
            newHeavyPos = newHeavyPos / sum(newHeavyPos);

            newX(i_heavy,:) = newHeavyPos;

            % 2c-ii) Çarpýþma sonrasý hafif cisim konumu
            % X_light' = lightPos + rand*( (heavyMass/(heavyMass+lightMass)) * (heavyPos - lightPos) )
            alphaRand2 = rand;
            newLightPos = lightPos ...
                + inertiaCoefficient * alphaRand2 * ((heavyMass/(heavyMass + lightMass)) .* (heavyPos - lightPos));

            newLightPos(newLightPos<0) = 0;
            sL = sum(newLightPos);
            if sL == 0
                newLightPos = rand(1,d);
            end
            newLightPos = newLightPos / sum(newLightPos);

            newX(i_light,:) = newLightPos;
        end

        % Eðer popSize tekse, ortada kalan birey (sortedIdx(halfPop+1)) sabit kalabilir.
        if mod(popSize,2) == 1
            midIdx = halfPop + 1;
            newX(midIdx,:) = sortedX(midIdx,:);
        end

        % 2d) Yeni popülasyon fitness'larýný hesapla
        tempFitness = zeros(popSize,1);
        for i = 1:popSize
            tempFitness(i) = objfun(newX(i,:));
        end

        % 2e) Yeni popülasyon X'e aktar
        X = newX;
        fitness = tempFitness;

        % 2f) En iyi çözümü güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = X(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % en iyi negatif Sharpe
    xOPT = bestSol;  % en iyi aðýrlýklar
end
