%% ES.m
% Evolution Strategy (ES) ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1 normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerle benzer þekilde tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) ES Parametreleri
mu            = 23;       % Ebeveyn popülasyonu boyutu
lambda        = 40;       % Çocuk (offspring) sayýsý
maxIter       = 1000;      % Maksimum iterasyon (jenerasyon)
sigmaInit     = 0.2;      % Baþlangýç mutasyon standard sapmasý
tau           = 0.1;      % Self-adaptation scaling param (öðrenme oraný)
% (tau ile sigma güncellenecek; isterseniz sabit sigma da yapabilirsiniz.)

%% 3) ES'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = esAlgorithmSharpe(data, mu, lambda, maxIter, sigmaInit, tau);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif Sharpe'ý minimize ettik, geri çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('ES Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_ES.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

% xOPT'yi kaydet
startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

% Kovaryans matrisini kaydet (covMatrixES)
covES = evalin('base','covMatrixES');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixES", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covES, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixES), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%        Aþaðýda yerel (local) esAlgorithmSharpe fonksiyonu              %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = esAlgorithmSharpe(data, mu, lambda, maxIter, sigmaInit, tau)

    [n, d] = size(data);
    muRet = mean(data);   % Ortalama getiriler
    S     = cov(data);    % Kovaryans matrisi
    rf    = 0.00;         % Risksiz faiz (burada 0 kabul)
    assignin('base','covMatrixES', S);  % Excel'e kaydetmek için workspace'e at

    % Sharpe oranýnýn negatifini minimize ediyoruz
    objfun = @(w) -((w * muRet' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç ebeveyn popülasyonunu oluþturma
    % Her birey: (weight vector w: 1xd) + (sigma scalar)
    % w in [0,1]^d, sum=1
    parents = cell(mu,1);
    fitnessParent = zeros(mu,1);

    for i = 1:mu
        w_rand = rand(1,d);
        w_rand = w_rand / sum(w_rand);  % normalize
        parents{i}.w = w_rand;
        parents{i}.sigma = sigmaInit;
        fitnessParent(i) = objfun(w_rand);
    end

    % En iyi çözümü kaydet
    [bestVal, bestIdx] = min(fitnessParent);
    bestSol = parents{bestIdx}.w;
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) ES Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Çocuk üretimi (lambda adet)
        offspring = cell(lambda, 1);
        fitnessOffspring = zeros(lambda,1);

        for k = 1:lambda
            % Rastgele bir ebeveyn seç
            pIndex = randi(mu);

            parentW     = parents{pIndex}.w;
            parentSigma = parents{pIndex}.sigma;

            % Self-adaptation: sigma'yý da mutate et
            % sigma' = sigma * exp(tau * N(0,1))
            newSigma = parentSigma * exp(tau * randn);

            % weights mutate
            % w' = w + sigma' * N(0, I_d)
            childW = parentW + newSigma*randn(1,d);

            % Short-selling kýsýtý => negatifleri sýfýrla, normalize
            childW(childW < 0) = 0;
            s = sum(childW);
            if s == 0
                childW = rand(1,d);
                childW = childW / sum(childW);
            else
                childW = childW / s;
            end

            offspring{k}.w = childW;
            offspring{k}.sigma = newSigma;
            fitnessOffspring(k) = objfun(childW);
        end

        % 2b) (mu+lambda) ES => ebeveyn ve çocuklarý birlikte deðerlendirip en iyileri seç
        allPop = [parents; offspring];
        allFit = [fitnessParent; fitnessOffspring];

        % En iyi mu bireyi seç
        [sortedFit, sortedIdx] = sort(allFit, 'ascend');  % küçük => iyi
        newParents = cell(mu,1);
        for mIdx = 1:mu
            newParents{mIdx} = allPop{sortedIdx(mIdx)};
        end
        parents = newParents;

        % Yeni ebeveynlerin fitness'ýný belirle
        fitnessParent = sortedFit(1:mu);

        % En iyi çözüm güncelle
        if sortedFit(1) < bestVal
            bestVal = sortedFit(1);
            bestSol = parents{1}.w; % listede ilk en iyi
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;
    xOPT = bestSol;  % en iyi aðýrlýklar

end
