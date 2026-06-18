%% SA.m
% Simulated Annealing (SA) ile Sharpe oranýný maksimize etme
% NOT: Short-selling (negatif aðýrlýk) yok => negatifleri 0'a, ardýndan sum=1'e normalize et.
% Excel okuma ve yazma iþlemleri, diðer örneklerdekiyle ayný mantýktadýr.

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris (n gözlem, d varlýk)

%% 2) SA Parametreleri
maxIter = 1000;      % Maksimum iterasyon
T0      = 1.0;       % Baþlangýç sýcaklýk (Temperature)
alpha   = 0.99;      % Soðuma oraný (cooling rate)
% Not: Bazen soðuma için T = T / log(1 + iter) vb. seçenekler de vardýr.

%% 3) SA'yý Çalýþtýr
[fOPT, xOPT, bestHistory] = saAlgorithmSharpe(data, maxIter, T0, alpha);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif olarak minimize ettiðimiz için ters çevirmek lazým
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5);
xlabel('Iterasyon');
ylabel('Sharpe Oraný');
title('Simulated Annealing Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_SA.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covSA = evalin('base','covMatrixSA');  % base workspace'ten kovaryans matrisi çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixSA", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covSA, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixSA), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%       Aþaðýda yerel (local) saAlgorithmSharpe fonksiyonu               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = saAlgorithmSharpe(data, maxIter, T0, alpha)
    [n, d] = size(data);
    mu = mean(data);       
    S  = cov(data);        
    rf = 0.00;             
    assignin('base','covMatrixSA', S);  % Excel'e kaydetmek için workspace'e at

    % Amaç Fonksiyonu: Negatif Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% 1) Baþlangýç Çözümü
    currSol = rand(1,d);
    currSol = currSol / sum(currSol);   % normalize
    currFit = objfun(currSol);

    bestSol = currSol;
    bestFit = currFit;

    bestHistory = zeros(maxIter,1);
    bestHistory(1) = bestFit;

    T = T0;  % baþlangýç sýcaklýk

    %% 2) SA Ana Döngüsü
    for iter = 2:maxIter
        
        % 2a) Komþu çözüm (neighbor) oluþtur
        newSol = currSol;
        % Basit "perturbation": rastgele bir boyutu seç, biraz deðiþtir
        k = randi(d);
        epsilon = (rand - 0.5)*0.1;  % küçük bir deðiþiklik, örnek: [-0.05, +0.05]
        newSol(k) = newSol(k) + epsilon;

        % Short-selling yok -> negatifleri 0'a çek, normalize
        newSol(newSol < 0) = 0;
        s = sum(newSol);
        if s == 0
            newSol = rand(1,d);
        end
        newSol = newSol / sum(newSol);

        % 2b) Yeni çözüme ait fitness
        newFit = objfun(newSol);

        % 2c) Kabul Kriteri
        % Eþik: exp(-(newFit - currFit)/T)
        % Çünkü minimizasyon: eðer newFit < currFit ise direk kabul
        % yoksa rastgele þansa baðlý
        if newFit < currFit
            % iyiyse direkt kabul
            currSol = newSol;
            currFit = newFit;
        else
            % kötü bir çözüm olabilir, olasýlýk dahilinde kabul
            delta = (newFit - currFit);
            acceptProb = exp(-delta / T);
            if rand < acceptProb
                currSol = newSol;
                currFit = newFit;
            end
        end

        % En iyi çözüm güncelle
        if currFit < bestFit
            bestFit = currFit;
            bestSol = currSol;
        end

        % Sýcaklýðý düþür (T -> alpha * T)
        T = alpha * T;

        bestHistory(iter) = bestFit;
    end

    fOPT = bestFit;   % Negatif Sharpe
    xOPT = bestSol;   % En iyi aðýrlýklar
end
