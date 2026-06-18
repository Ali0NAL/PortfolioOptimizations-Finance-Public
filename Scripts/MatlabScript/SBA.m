%% SBA.m
% Soccer-Based Algorithm (SBA) ile Sharpe Oraný Maksimize Etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerle benzer mantýkta tutulmuþtur.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) SBA Parametreleri
popSize    = 23;    % Oyuncu sayýsý (Takýmdaki toplam oyuncu)
maxIter    = 1000;   % Maksimum iterasyon
passRate   = 0.7;   % Pas (pass) aþamasýný uygulama olasýlýðý
shootRate  = 0.3;   % Þut (shoot) aþamasýný uygulama olasýlýðý
dribbleFactor = 0.1;% Dribble sýrasýnda uygulanacak küçük rastgele deðiþim

%% 3) SBA Algoritmasýný Çalýþtýr
[fOPT, xOPT, bestHistory] = sbaAlgorithmSharpe(data, popSize, maxIter, passRate, shootRate, dribbleFactor);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif minimize edildiði için Sharpe'a dönmek için -1 çarpýyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Soccer-Based Algorithm (SBA) Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_SBA.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covSBA = evalin('base','covMatrixSBA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixSBA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covSBA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixSBA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%    Aþaðýda yerel (local) sbaAlgorithmSharpe fonksiyonu tanýmlanmýþtýr.  %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = sbaAlgorithmSharpe(data, popSize, maxIter, passRate, shootRate, dribbleFactor)
    [n, d] = size(data);
    mu = mean(data);      
    S  = cov(data);       
    rf = 0.00;            
    assignin('base','covMatrixSBA', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu = Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Oyuncu (player) konumlarýnýn baþlangýcý
    players = zeros(popSize, d);
    fitness = zeros(popSize,1);

    for i = 1:popSize
        wRand = rand(1,d);
        wRand = wRand / sum(wRand);  % normalize
        players(i,:) = wRand;
        fitness(i)    = objfun(wRand);
    end

    % En iyi çözüm (en düþük fitness = en yüksek Sharpe)
    [bestVal, bestIdx] = min(fitness);
    bestSol = players(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) SBA Ana Döngüsü
    for iter = 2:maxIter

        % 2a) Tüm oyunculara "pas (pass)" veya "þut (shoot)" þansý ver
        for i = 1:popSize

            if rand < passRate
                % PASS Phase
                % Bir baþka oyuncuyla "pas" etkileþimi
                j = randi(popSize);
                while j == i
                    j = randi(popSize);
                end
                % Pass: player(i) topu player(j)'ye geçirmeye çalýþýr
                % Basit mantýk: player(i) konumu => player(i) + random * (player(j) - player(i))
                newSolPass = players(i,:) + rand(1,d).*(players(j,:) - players(i,:));

                % Short-selling kýsýtý
                newSolPass(newSolPass<0) = 0;
                s = sum(newSolPass);
                if s == 0
                    newSolPass = rand(1,d);
                end
                newSolPass = newSolPass / sum(newSolPass);

                newFit = objfun(newSolPass);
                if newFit < fitness(i)
                    players(i,:) = newSolPass;
                    fitness(i) = newFit;
                end
            end

            if rand < shootRate
                % SHOOT Phase
                % Oyuncu, "kaleye þut" (intensification) fikriyle
                % konumunu iyileþtirme yönünde dribbleFactor kadar rastgele deðiþtirir
                newSolShoot = players(i,:);
                idx = randi(d);
                % Dribble +/- aralýðýnda ufak deðiþim
                delta = (rand - 0.5)*2 * dribbleFactor;
                newSolShoot(idx) = newSolShoot(idx) + delta;

                % Short-selling yok
                newSolShoot(newSolShoot<0) = 0;
                s2 = sum(newSolShoot);
                if s2 == 0
                    newSolShoot = rand(1,d);
                end
                newSolShoot = newSolShoot / sum(newSolShoot);

                newFitShoot = objfun(newSolShoot);
                if newFitShoot < fitness(i)
                    players(i,:) = newSolShoot;
                    fitness(i) = newFitShoot;
                end
            end
        end

        % 2b) En iyi oyuncu güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestSol = players(currBestIdx,:);
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % Negatif Sharpe
    xOPT = bestSol;  % En iyi portföy vektörü
end
