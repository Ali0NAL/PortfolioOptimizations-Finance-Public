%% TLBO.m
% Teaching-Learning-Based Optimization (TLBO) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz => negatifleri 0'a, sum=1'e normalize et.
% Excel okuma/yazma, diðer örneklerle benzer mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V124';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) TLBO Parametreleri
popSize = 23;    % Sýnýftaki öðrenci (öðrenen) sayýsý
maxIter = 1000;   % Maksimum iterasyon (öðrenim turu)

%% 3) TLBO'yu Çalýþtýr
[fOPT, xOPT, bestHistory] = tlboAlgorithmSharpe(data, popSize, maxIter);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize ediyorduk, tekrar - iþareti ile Sharpe'a dönüyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('TLBO Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_TLBO.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covTLBO = evalin('base','covMatrixTLBO');  % base workspace'ten kovaryans matrisi çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixTLBO", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covTLBO, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixTLBO), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%       Aþaðýda yerel (local) tlboAlgorithmSharpe fonksiyonu             %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = tlboAlgorithmSharpe(data, popSize, maxIter)
    [n, d] = size(data);
    mu = mean(data);          % Ortalama getiriler
    S  = cov(data);           % Kovaryans matrisi
    rf = 0.00;                % Risksiz faiz oraný (örnek)
    assignin('base','covMatrixTLBO', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (negatif Sharpe)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu (Öðrenciler)
    pop = zeros(popSize, d);
    fitness = zeros(popSize,1);

    for i = 1:popSize
        wRand = rand(1,d);
        wRand = wRand / sum(wRand);  % normalize
        pop(i,:) = wRand;
        fitness(i) = objfun(wRand);
    end

    % En iyi çözüm takibi
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) TLBO Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Teacher Phase
        % Öðretmen (teacher) = en iyi öðrenci (min fitness)
        [~, tIdx] = min(fitness);
        teacher = pop(tIdx,:);

        % Sýnýf ortalamasý
        meanSol = mean(pop,1);  % her sütunun ortalamasý

        % "Teaching factor" TF = randi([1 2]) (genelde 1 veya 2)
        TF = randi([1 2]);

        for i = 1:popSize
            % yeni çözüm: pop(i,:) + rand*(teacher - TF*meanSol)
            newSol = pop(i,:) + rand(1,d).*(teacher - TF*meanSol);

            % Short-selling yok => negatifleri 0, normalize
            newSol(newSol<0) = 0;
            s = sum(newSol);
            if s == 0
                newSol = rand(1,d);
            end
            newSol = newSol / sum(newSol);

            newFit = objfun(newSol);
            if newFit < fitness(i)
                pop(i,:) = newSol;
                fitness(i) = newFit;
            end
        end

        % 2b) Learner Phase
        % Öðrenciler ikili etkileþimle öðrenir
        for i = 1:popSize
            % Rastgele baþka bir öðrenci seç
            j = randi(popSize);
            while j == i
                j = randi(popSize);
            end

            if fitness(i) < fitness(j)
                % pop(i) daha iyi => pop(i) = pop(i) + rand*(pop(i) - pop(j))
                newSol = pop(i,:) + rand(1,d).*(pop(i,:) - pop(j,:));
            else
                % pop(j) daha iyi => pop(i) = pop(i) + rand*(pop(j) - pop(i))
                newSol = pop(i,:) + rand(1,d).*(pop(j,:) - pop(i,:));
            end

            % short-selling yok => negatif 0, normalize
            newSol(newSol<0) = 0;
            s = sum(newSol);
            if s == 0
                newSol = rand(1,d);
            end
            newSol = newSol / sum(newSol);

            newFit = objfun(newSol);
            if newFit < fitness(i)
                pop(i,:) = newSol;
                fitness(i) = newFit;
            end
        end

        % 2c) En iyi çözümü güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;   % Negatif Sharpe
    xOPT = bestSol;   % En iyi aðýrlýklar
end
