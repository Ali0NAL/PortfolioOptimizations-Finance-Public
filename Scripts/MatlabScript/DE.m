%% DE.m
% Differential Evolution (DE) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, ABC kodundakiyle ayný mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) DE Parametreleri
popSize  = 23;     % Popülasyon boyutu (DE'deki birey sayýsý)
F        = 0.7;    % Mutasyon (ölçekleme) faktörü
CR       = 0.9;    % Çaprazlama (crossover) olasýlýðý
maxIter  = 1000;   % Maksimum iterasyon sayýsý

%% 3) DE'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = deAlgorithmSharpe(data, popSize, F, CR, maxIter);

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
title('DE Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
% Kovaryans matrisinin kaydý için, deAlgorithmSharpe içinde "assignin" ile base workspace'e attýk.

% Kaydedilecek Excel dosyasý
newExcelPath = 'Data/OutputData/SON/DataEmergingOutput_DE.xlsx';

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

% 6b) Kovaryans matrisini kaydet (covMatrixDE)
covDE = evalin('base','covMatrixDE');  % base workspace'ten çek

startRow = startRow + size(xOPT,1) + 2;  % xOPT tablosunun altýna yazmak
writematrix("covMatrixDE", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covDE, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixDE), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%            Aþaðýda yerel (local) deAlgorithmSharpe fonksiyonu           %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

function [fOPT, xOPT, bestHistory] = deAlgorithmSharpe(data, popSize, F, CR, maxIter)
    % data    : n x d veri (varlýk gözlemleri)
    % popSize : DE popülasyon boyutu
    % F       : Mutasyon (ölçek) faktörü
    % CR      : Crossover (karþýlaþtýrma) oraný
    % maxIter : Maksimum iterasyon

    [n, d] = size(data);
    mu = mean(data);       % ortalama getiriler
    S  = cov(data);        % kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný (bu örnekte 0 kabul)
    assignin('base','covMatrixDE', S);  % Workspace'e at (Excel'e kaydetmek için)

    % Amaç Fonksiyonu: Sharpe Oraný (negatif olarak)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Rastgele baþlangýç popülasyonu
    pop = rand(popSize, d);
    for i = 1:popSize
        pop(i,:) = pop(i,:) / sum(pop(i,:));  % normalize
    end

    % Popülasyonun fitness deðerleri
    fitness = zeros(popSize,1);
    for i = 1:popSize
        fitness(i) = objfun(pop(i,:));
    end

    % En iyi çözüm kaydý
    [bestVal, bestIdx] = min(fitness);
    bestSol = pop(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) DE Ana Döngüsü
    for iter = 2:maxIter

        for i = 1:popSize

            % Rastgele 3 farkli indeks seç (r1, r2, r3 != i)
            inds = randperm(popSize, 3);
            while any(inds == i)
                inds = randperm(popSize, 3);
            end
            r1 = inds(1); 
            r2 = inds(2);
            r3 = inds(3);

            % 2a) Mutasyon (vektor)
            % v = pop(r1) + F*( pop(r2) - pop(r3) )
            v = pop(r1,:) + F*(pop(r2,:) - pop(r3,:));

            % 2b) Crossover
            u = pop(i,:);  % trial vector
            for j = 1:d
                if rand <= CR
                    u(j) = v(j);
                end
            end

            % 2c) Short-selling kýsýtý -> negatifleri sýfýrla, tekrar normalize
            u(u<0) = 0;
            su = sum(u);
            if su == 0
                % Eðer her þey sýfýrlanýrsa, yeniden rastgele deðer
                u = rand(1,d);
            end
            u = u / sum(u);

            % 2d) Yeni çözümün fitness'ýný hesapla
            newFit = objfun(u);

            % 2e) Seçilim (kötüyse reddet, iyiyse kabul)
            if newFit < fitness(i)
                pop(i,:)   = u;
                fitness(i) = newFit;
            end
        end

        % En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx,:);
        end

        % Tarihçe kaydý
        bestHistory(iter) = bestVal;
    end

    % 3) En iyi sonucu döndür
    fOPT = bestVal;  % en düþük deðer (negatif Sharpe)
    xOPT = bestSol;  % en iyi çözüm

end
