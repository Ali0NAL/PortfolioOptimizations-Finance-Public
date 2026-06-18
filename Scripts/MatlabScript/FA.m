%% FA.m 
% Firefly Algorithm (FA) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';  % Örnek isim
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (örn. A:W)

%% 2) Firefly Algoritmasý Parametreleri
popSize = 23;    % Popülasyon boyutu
maxIter = 1000;   % Maksimum iterasyon

% Firefly parametreleri
alpha  = 0.25;   % Rastgelelik (randomization) parametresi
beta0  = 1.0;    % Çekicilik (attraction) sabiti
gamma  = 1.0;    % Absorpsiyon katsayýsý (light absorption coefficient)

%% 3) FA'yý Çalýþtýr
[fOPT, xOPT, bestHistory] = fireflyAlgorithmSharpe(data, popSize, maxIter, alpha, beta0, gamma);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif iþaretle minimize ettiðimiz için geri çeviriyoruz

disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði (Sharpe Oraný)
figure;
plot(-bestHistory, 'LineWidth', 1.5);  % Negatif iþaretle düzeltilmiþ
xlabel('Ýterasyon');
ylabel('Sharpe Oraný');
title('Firefly Algorithm - Sharpe Oraný Ýyileþme Grafiði');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
% Kaydedilecek Excel dosyasý
newExcelPath = 'Data/OutputData/DataEmergingOutput_FA.xlsx';  % Düzenleyin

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

% 6b) Kovaryans matrisini kaydet (covMatrixFA)
covFA = evalin('base','covMatrixFA');  % base workspace'ten çek
startRow = startRow + size(xOPT,1) + 2;  
writematrix("covMatrixFA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covFA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixFA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%           Aþaðýda yerel (local) fireflyAlgorithmSharpe fonksiyonu        %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = fireflyAlgorithmSharpe(data, popSize, maxIter, alpha, beta0, gamma)
    % data    : n x d veri (varlýk gözlemleri)
    % popSize : Firefly popülasyon boyutu
    % maxIter : Maksimum iterasyon sayýsý
    % alpha   : Rastgelelik parametresi
    % beta0   : Temel çekicilik katsayýsý
    % gamma   : Absorpsiyon katsayýsý

    [n, d] = size(data);
    mu = mean(data);  % ortalama getiriler
    S  = cov(data);   % kovaryans matrisi
    rf = 0.00;        % Risksiz faiz oraný (veri setinde varsa 0'a yakýn olabilir)
    
    % Excel'e kaydetmek için workspace'e at (isteðe baðlý)
    assignin('base','covMatrixFA', S);

    % Amaç Fonksiyonu: Sharpe Oraný (negatifle)
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Popülasyonu
    % Rastgele çözümler üret ve normalize et
    fireflies = rand(popSize, d);
    for i = 1:popSize
        fireflies(i,:) = fireflies(i,:) / sum(fireflies(i,:));
    end

    % Her firefly için fitness (negatif Sharpe)
    fitness = zeros(popSize,1);
    for i = 1:popSize
        fitness(i) = objfun(fireflies(i,:));
    end

    % En iyi çözüm kaydý
    [bestVal, bestIdx] = min(fitness);
    bestSol = fireflies(bestIdx,:);
    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestVal;

    %% 2) FA Ana Döngüsü
    for iter = 2:maxIter
        % Tüm ateþböceklerini tek tek gez
        for i = 1:popSize
            for j = 1:popSize
                % j daha parlak (daha iyi) ise, i j'ye doðru hareket eder
                if fitness(j) < fitness(i)
                    % Uzaklýk hesabý (Euclidean mesafe)
                    r_ij = norm(fireflies(i,:) - fireflies(j,:));

                    % Beta hesaplama (çekicilik)
                    % beta(r) = beta0 * exp(-gamma * r^2)
                    beta = beta0 * exp(-gamma * (r_ij^2));

                    % Güncelleme formülü:
                    % x_i = x_i + beta * (x_j - x_i) + alpha * (rand - 0.5)
                    fireflies(i,:) = fireflies(i,:) ...
                                     + beta * (fireflies(j,:) - fireflies(i,:)) ...
                                     + alpha * (rand(1,d) - 0.5);

                    % Negatifleri sýfýrla, sonra normalize et
                    newSol = fireflies(i,:);
                    newSol(newSol < 0) = 0;
                    s = sum(newSol);
                    if s == 0
                        newSol = rand(1,d); % eðer hepsi 0 olursa rastgele ata
                    end
                    newSol = newSol / sum(newSol);

                    fireflies(i,:) = newSol;
                    fitness(i) = objfun(fireflies(i,:));

                    % En iyi çözüm güncelle
                    if fitness(i) < bestVal
                        bestVal = fitness(i);
                        bestSol = fireflies(i,:);
                    end
                end
            end
        end

        bestHistory(iter) = bestVal;
    end

    fOPT = bestVal;  % Negatif Sharpe (minimize edilen)
    xOPT = bestSol;  % En iyi çözüm
end
