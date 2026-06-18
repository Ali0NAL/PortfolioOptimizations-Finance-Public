%% PBIL.m
% Population-Based Incremental Learning (PBIL) ile Sharpe Oranýný Maksimize Etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatif deðerleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerle benzer mantýkta.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V15';
filename = 'Data/MatlabData/1v15/1v15DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) PBIL Parametreleri
popSize    = 23;      % Her iterasyonda üreteceðimiz örnek (birey) sayýsý
maxIter    = 1000;     % Maksimum iterasyon (PBIL güncelleme sayýsý)
alpha      = 0.3;     % Öðrenme oraný (distribution update rate)
mutationProb = 0.1;   % Mutasyon olasýlýðý
mutationShift = 0.1;  % Mutasyon miktarý (p vektöründe +/-)

%% 3) PBIL'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = pbilAlgorithmSharpe(data, popSize, maxIter, ...
    alpha, mutationProb, mutationShift);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif olarak minimize ettiðimiz için ters çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('PBIL Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
% PBIL içinde "assignin" ile base workspace'e gönderilen kovaryans matrisi çekilir.
newExcelPath = 'Data/OutputData/DataEmergingOutput_PBIL.xlsx';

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

% 6b) Kovaryans matrisini kaydet (covMatrixPBIL)
covPBIL = evalin('base','covMatrixPBIL');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixPBIL", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covPBIL, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixPBIL), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) pbilAlgorithmSharpe fonksiyonu            %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = pbilAlgorithmSharpe(data, popSize, maxIter, ...
    alpha, mutationProb, mutationShift)

    [n, d] = size(data);
    mu = mean(data);      
    S  = cov(data);       
    rf = 0.00;            
    assignin('base','covMatrixPBIL', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu (negatif Sharpe)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    % PBIL: Distribution vector p (mean) in [0,1]^d
    % Baþlangýçta rastgele (veya sabit, mesela p=0.5(1 x d)) alabiliriz.
    p = rand(1, d);  % her varlýk için [0,1] aralýðýnda baþlat

    % En iyi deðerlerin takibi
    bestSol = zeros(1,d);
    bestVal = inf;

    bestHistory = zeros(maxIter,1);

    for iter = 1:maxIter

        % 1) Rastgele popülasyon oluþtur (popSize birey)
        %    Her birey = d boyutlu, ~ Normal(p(i), 0.1^2) gibi bir yaklaþým da olur.
        %    Burada basitçe p(i)'nin etrafýnda küçük sapma modeli (örnek):
        sigma = 0.1;  % sabit bir standard sapma
        pop = zeros(popSize, d);
        for i = 1:popSize
            % Normal daðýlýmdan örnekle
            sample = p + sigma*randn(1,d);
            % [0,1] aralýðýna clamp
            sample(sample < 0) = 0;
            sample(sample > 1) = 1;
            % short-selling kýsýtýna uygun normalize et
            if sum(sample) == 0
                sample = rand(1,d);  % hepsi 0 olduysa rastgele at
            end
            sample = sample / sum(sample);
            pop(i,:) = sample;
        end

        % 2) Bireylerin fitness'ýný hesapla, en iyiyi bul
        fitness = zeros(popSize,1);
        for i = 1:popSize
            fitness(i) = objfun(pop(i,:));
        end
        [currBestVal, currBestIdx] = min(fitness);

        % 3) Gerekirse global en iyiyi güncelle
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = pop(currBestIdx,:);
        end

        % 4) Distribution Update (p <- (1-alpha)*p + alpha*bestIndividual)
        bestInd = pop(currBestIdx,:);
        p = (1 - alpha)*p + alpha*bestInd;

        % 5) Mutation (her boyutta belirli bir olasýlýkla p(i)'yi kaydýr)
        for dim = 1:d
            if rand < mutationProb
                % +/- bir miktar
                if rand < 0.5
                    p(dim) = p(dim) - mutationShift;
                else
                    p(dim) = p(dim) + mutationShift;
                end
                % [0,1] sýnýrý
                if p(dim) < 0, p(dim) = 0; end
                if p(dim) > 1, p(dim) = 1; end
            end
        end

        % 6) Kayýt
        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % negatif Sharpe
    xOPT = bestSol;  % en iyi birey

end
