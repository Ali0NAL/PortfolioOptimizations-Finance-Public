%% BAT.m

% Bat Algoritmasý ile Sharpe oranýný maksimize etmek

% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.

% Excel okuma ve yazma iþlemleri deðiþmeden kalmýþtýr.

clc; clear; close all;

%% 1) Verileri Oku

specifiedSheetName = '1V23';

filename = 'Data/MatlabData/1v23/1v23DataDeveloped.xlsx';

data = xlsread(filename, 1, 'A:W'); % n x d matris

%% 2) Bat Algoritmasý Parametreleri

popSize = 23; % Popülasyon boyutu
maxIter = 1000; % Maksimum iterasyon
fmin = 0; % Minimum frekans
efmax = 2; % Maksimum frekans
alpha = 0.9; % Amplitüd azaltma faktörü
gamma = 0.9; % Darbe oraný arttýrma faktörü
r0 = 0.5; % Baþlangýç darbe oraný
A0 = 1; % Baþlangýç genliði

%% 3) Bat Algoritmasýný Çalýþtýr

[fOPT, xOPT, bestHistory] = batAlgorithmSharpe(data, popSize, maxIter, fmin, efmax, alpha, gamma, r0, A0);

%% 4) Sonuçlarý Yazdýr

disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT); % Negatif iþaretle minimize ettiðimiz için geri çeviriyoruz

disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði

figure;
plot(-bestHistory, 'LineWidth', 1.5); % Negatif iþaretle düzeltilmiþ
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Bat Algoritmasý Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)

% Kovaryans matrisinin kaydý için, batAlgorithm içinde "assignin" ile base workspace'e attýk.

% Kaydedilecek Excel dosyasý
newExcelPath = 'Data/OutputData/SON/DataDevelopedOutput_BAT.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);
end

% 6a) xOPT'yi kaydet
startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, 'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, 'Range', ['B' num2str(startRow)]);

% 6b) Kovaryans matrisini kaydet (covMatrixBAT)
covBAT = evalin('base','covMatrixBAT'); % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2; % xOPT tablosunun altýna yazmak
writematrix("covMatrixBAT", newExcelPath, 'Sheet', specifiedSheetName, 'Range', ['A' num2str(startRow)]);
writematrix(covBAT, newExcelPath, 'Sheet', specifiedSheetName, 'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixBAT), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Aþaðýda yerel (local) batAlgorithm fonksiyonu %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = batAlgorithmSharpe(data, popSize, maxIter, fmin, efmax, alpha, gamma, r0, A0)

    % data : n x d veri (varlýk gözlemleri)
    % popSize : Koloni popülasyonu
    % maxIter : Maksimum iterasyon
    % fmin, efmax : Frekans aralýðý
    % alpha : Genlik azaltma faktörü
    % gamma : Darbe oraný arttýrma faktörü

    [n, d] = size(data);
    mu = mean(data); % Ortalama getiriler
    S = cov(data); % Kovaryans matrisi
    rf = 0.00; % Risksiz faiz oraný (%0 olarak varsayýldý. Veri setinde iþlendi)

    assignin('base','covMatrixBAT', S); % Workspace'e at (Excel'e kaydetmek için)

    % Amaç Fonksiyonu: Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w')); % Negatif iþaretle minimize

    %% Baþlangýç popülasyonu ve hýzlar
    pop = rand(popSize, d);
    for i = 1:popSize
        pop(i,:) = pop(i,:) / sum(pop(i,:)); % Normalize
    end
    velocity = zeros(popSize, d);

    % Frekans, darbe oraný ve genlikler
    freq = zeros(popSize, 1);
    r = r0 * ones(popSize, 1);
    A = A0 * ones(popSize, 1);

    % Fitness hesaplama
    fitness = zeros(popSize, 1);
    for i = 1:popSize
        fitness(i) = objfun(pop(i,:));
    end

    % En iyi çözüm kaydý
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx, :);
    bestHistory = zeros(maxIter, 1);
    bestHistory(1) = bestVal;

    %% Bat Algoritmasý Ana Döngüsü
    for iter = 2:maxIter

        for i = 1:popSize

            % Frekans güncelleme
            freq(i) = fmin + (efmax - fmin) * rand;

            % Yeni hýz ve çözüm oluþturma
            velocity(i,:) = velocity(i,:) + (pop(i,:) - bestSol) * freq(i);
            newSol = pop(i,:) + velocity(i,:);

            % Negatifleri sýfýrla, normalize et
            newSol(newSol < 0) = 0;
            s = sum(newSol);
            if s == 0, newSol = rand(1, d); end
            newSol = newSol / sum(newSol);

            % Rastgele darbe kontrolü
            if rand > r(i)
                newSol = bestSol + 0.001 * randn(1, d);

                % Negatifleri sýfýrla, normalize et
                newSol(newSol < 0) = 0;
                s = sum(newSol);
                if s == 0, newSol = rand(1, d); end
                newSol = newSol / sum(newSol);
            end

            % Yeni çözümün kabul edilmesi
            newFit = objfun(newSol);
            if newFit < fitness(i) && rand < A(i)
                pop(i,:) = newSol;
                fitness(i) = newFit;

                % Genlik ve darbe oraný güncelle
                A(i) = alpha * A(i);
                r(i) = r(i) * (1 - exp(-gamma * iter));
            end
        end

        % En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx, :);
        end
        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal; % En düþük deðer (negatif Sharpe oraný)
    xOPT = bestSol; % En iyi çözüm
end
