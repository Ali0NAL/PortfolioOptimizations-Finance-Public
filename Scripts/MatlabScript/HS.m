%% HS.m
% Harmony Search (HS) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki örneklerdekiyle ayný mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V17';
filename = 'Data/MatlabData/1v17/1v17DataDeveloped.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) HS Parametreleri
HMS   = 23;     % Harmony Memory Size (popülasyon boyutu)
maxIter = 1000;  % Maksimum iterasyon
HMCR  = 0.9;    % Harmony Memory Considering Rate
PAR   = 0.3;    % Pitch Adjusting Rate
bw    = 0.05;   % Pitch adjust range (bandwidth)

%% 3) HS'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = hsAlgorithmSharpe(data, HMS, maxIter, HMCR, PAR, bw);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için geri çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Harmony Search (HS) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataDevelopedOutput_HS.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covHS = evalin('base','covMatrixHS');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixHS", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covHS, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixHS), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%      Aþaðýda yerel (local) hsAlgorithmSharpe fonksiyonu                 %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = hsAlgorithmSharpe(data, HMS, maxIter, HMCR, PAR, bw)
    [n, d] = size(data);
    mu = mean(data);       % Ortalama getiriler
    S  = cov(data);        % Kovaryans matrisi
    rf = 0.00;             % Risksiz faiz oraný
    assignin('base','covMatrixHS', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Harmony Memory (HM) Baþlangýcý
    HM = zeros(HMS, d);  % her satýr 1 harmony (çözüm)
    fitness = zeros(HMS,1);

    for i = 1:HMS
        wRand = rand(1,d);
        wRand = wRand / sum(wRand);  % normalize (short-selling yok)
        HM(i,:) = wRand;
        fitness(i) = objfun(wRand);
    end

    % En iyi çözüm takibi
    [bestVal, bestIdx] = min(fitness);
    bestSol = HM(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) HS Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Yeni harmony "newSol" oluþtur
        newSol = zeros(1,d);
        for j = 1:d
            if rand < HMCR
                % Harmony memory'den al
                idx = randi(HMS);
                newSol(j) = HM(idx, j);

                % Pitch adjust?
                if rand < PAR
                    % newSol(j) = newSol(j) +/- random * bw
                    % basitçe +/- seçecek bir rasgele. 
                    if rand < 0.5
                        newSol(j) = newSol(j) + rand*bw;
                    else
                        newSol(j) = newSol(j) - rand*bw;
                    end
                end
            else
                % Rastgele deðer
                newSol(j) = rand;
            end
        end

        % 2b) Short-selling yok => negatifleri 0, sonra normalize
        newSol(newSol < 0) = 0;
        s = sum(newSol);
        if s == 0
            newSol = rand(1,d);
        end
        newSol = newSol / sum(newSol);

        % 2c) Yeni harmony'nin fitness'ý
        newFit = objfun(newSol);

        % 2d) Harmony memory'yi güncelle (en kötü yerine koy if newFit daha iyi)
        [worstVal, worstIdx] = max(fitness);
        if newFit < worstVal
            HM(worstIdx,:) = newSol;
            fitness(worstIdx) = newFit;
        end

        % 2e) En iyi çözümü güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = HM(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;   % Negatif Sharpe
    xOPT = bestSol;   % En iyi aðýrlýk vektörü

end
