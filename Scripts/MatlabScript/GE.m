%% GE.m
% Grammar Evolution (GE) ile Sharpe oranýný maksimize etmek
% NOT: Short-selling (negatif aðýrlýk) istemiyoruz -> negatifleri 0'la, toplam=1'e normalize et.
% Excel okuma ve yazma iþlemleri, önceki kodlarla ayný mantýkta tutulmuþtur (ABC, DE, vb.).

clc; clear; close all;

%% 1) Verileri Oku
specifiedSheetName = '1V24';
filename = 'Data/MatlabData/1v24/1v24DataEmerging.xlsx';
data = xlsread(filename, 1, 'A:W');  % n x d matris

%% 2) GE Parametreleri
popSize        = 23;    % GE popülasyon boyutu
maxGenerations = 1000;   % Maksimum jenerasyon
codonSize      = 20;    % Genotip uzunluðu (her ifade için, basit örnekte)
pCrossover     = 0.7;   % Crossover olasýlýðý
pMutation      = 0.1;   % Mutasyon olasýlýðý
tournamentSize = 3;     % Turnuva seçimi boyutu
elitismCount   = 1;     % Kaç elit birey saklanacak

% Bu örnekte her birey = d adet genotip (her varlýk için bir expression).
% Alternatif olarak tek genotipten d ifadenin türemesi de mümkündür; ancak
% burada netlik için d ayrý genotip kullanýlacaktýr.

%% 3) GE'yi Çalýþtýr
[fOPT, xOPT, bestHistory] = geAlgorithmSharpe(data, popSize, maxGenerations, ...
    codonSize, pCrossover, pMutation, tournamentSize, elitismCount);

%% 4) Sonuçlarý Yazdýr
disp('Final Amaç Fonksiyonu Deðeri (Sharpe Oraný - Maksimize Edilen):');
disp(-fOPT);  % Negatif iþaretle minimize ettiðimiz için geri çeviriyoruz
disp('Final En Ýyi Aðýrlýklar (xOPT):');
disp(xOPT);

%% 5) Ýyileþme Grafiði
figure;
plot(-bestHistory, 'LineWidth', 1.5); 
xlabel('Jenerasyon');
ylabel('Sharpe Oraný');
title('GE Ýyileþme Grafiði (Sharpe Oraný)');
set(gcf,'color','white');

%% 6) Excel'e Kaydetme (xOPT ve kovaryans matrisi)
newExcelPath = 'Data/OutputData/DataEmergingOutput_GE.xlsx';

% Dosya yoksa oluþtur
if ~isfile(newExcelPath)
    writematrix([], newExcelPath);  
end

startRow = 1;
writematrix("xOPT", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(xOPT, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

covGE = evalin('base','covMatrixGE');  % workspace'ten kovaryans matrisi çek
startRow = startRow + size(xOPT,1) + 2;
writematrix("covMatrixGE", newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['A' num2str(startRow)]);
writematrix(covGE, newExcelPath, 'Sheet', specifiedSheetName, ...
            'Range', ['B' num2str(startRow)]);

disp(['xOPT ve kovaryans matrisi (covMatrixGE), Excel dosyasýna kaydedildi: ', newExcelPath]);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%         Aþaðýda yerel (local) geAlgorithmSharpe fonksiyonu             %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function [fOPT, xOPT, bestHistory] = geAlgorithmSharpe(data, popSize, ...
    maxGenerations, codonSize, pCrossover, pMutation, ...
    tournamentSize, elitismCount)

    [n, d] = size(data);
    mu = mean(data);       
    S  = cov(data);        
    rf = 0.00;             
    assignin('base','covMatrixGE', S);  % Excel'e kaydedebilmek için workspace'e at

    % Amaç Fonksiyonu: -Sharpe Oraný
    objfun = @(w) -((w * mu' - rf) / sqrt(w * S * w'));

    %% Basit bir grammar tanýmlamasý (BNF benzeri)
    % S -> <expr>
    % <expr> -> <expr><op><expr> | (<expr><op><expr>) | <number>
    % <op>   -> + | - | *
    % <number> -> sabit (ephemeral random constant) veya 0..9 rastgele
    %
    % Bu örnekte grammar'ý bir cell yapý ile tutup, 
    % mapping sýrasýnda codon deðerini mod alarak seçim yapacaðýz.

    grammar.rules = { ...
        {'<expr>'}, ...
        {'<expr><op><expr>','(<expr><op><expr>)','<number>'}, ... % production for <expr>
        {'+','-','*'}, ...  % production for <op>
        {'<digit>','<digit><digit>'} ... % production for <number> (örnek basit)
    };
    grammar.nonTerminals = {'<expr>','<op>','<number>'};
    grammar.startSymbol = '<expr>';

    % Not: Bu çok basit bir örnek. Gerçek uygulamada grammar daha detaylý olabilir.

    %% 1) Rastgele baþlangýç popülasyonu
    % Her birey = d adet genotype; genotype = [codonSize x 1] tam sayýlar
    population = cell(1, popSize);
    for i = 1:popSize
        individual.genotypes = cell(1,d);
        for dim = 1:d
            individual.genotypes{dim} = randi([0 255], 1, codonSize); 
            % 0..255 arasý codon örnek
        end
        population{i} = individual;
    end

    % Fitness vektörü
    fitness = zeros(popSize, 1);

    % Baþlangýç fitness hesabý
    for i = 1:popSize
        w = evaluateGEIndividual(population{i}, grammar, d);
        % short-selling yok -> negatifleri 0'la, normalize et
        w(w<0) = 0;
        s = sum(w);
        if s == 0
            w = rand(1,d);
            w = w/sum(w);
        else
            w = w / s;
        end
        fitness(i) = objfun(w);
    end

    [bestVal, bestIdx] = min(fitness);
    bestIndividual = population{bestIdx};
    bestW = evaluateGEIndividual(bestIndividual, grammar, d);
    bestHistory = zeros(maxGenerations,1);
    bestHistory(1) = bestVal;

    %% 2) GE Ana Döngüsü
    for gen = 2:maxGenerations

        newPopulation = cell(1, popSize);

        % 2a) Elitizm
        [sortedFitness, sortedIdx] = sort(fitness, 'ascend');
        for e = 1:elitismCount
            newPopulation{e} = population{sortedIdx(e)};
        end

        % 2b) Yeni bireyler üretimi (crossover + mutation)
        for k = (elitismCount+1):popSize
            % Turnuva seçimi
            p1 = tournamentSelectionGE(population, fitness, tournamentSize);
            p2 = tournamentSelectionGE(population, fitness, tournamentSize);

            child = p1; 
            % Crossover
            if rand < pCrossover
                child = crossoverGE(p1, p2, d);
            end
            % Mutasyon
            if rand < pMutation
                child = mutateGE(child, d);
            end
            newPopulation{k} = child;
        end

        % Popülasyon güncelle
        population = newPopulation;

        % 2c) Fitness hesapla
        for i = 1:popSize
            w = evaluateGEIndividual(population{i}, grammar, d);
            w(w<0) = 0;
            s = sum(w);
            if s == 0
                w = rand(1,d);
                w = w / sum(w);
            else
                w = w / s;
            end
            fitness(i) = objfun(w);
        end

        % 2d) En iyi çözüm güncelle
        [currBestVal, currBestIdx] = min(fitness);
        if currBestVal < bestVal
            bestVal = currBestVal;
            bestIndividual = population{currBestIdx};
        end

        bestHistory(gen) = bestVal;
    end

    % 3) En iyi bireyden aðýrlýk vektörü elde et
    xOPTraw = evaluateGEIndividual(bestIndividual, grammar, d);
    xOPTraw(xOPTraw < 0) = 0;
    if sum(xOPTraw) == 0
        xOPTraw = rand(1,d);
    end
    xOPT = xOPTraw / sum(xOPTraw);

    fOPT = bestVal;  % Negatif Sharpe

end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                Yardýmcý Fonksiyonlar (GE Örnek)                         %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% A) Bireyin d boyutlu ifadesini deðerlendirip vektör döndür
function w = evaluateGEIndividual(individual, grammar, d)
    w = zeros(1,d);
    for dim = 1:d
        genotype = individual.genotypes{dim};
        exprStr  = mapGenotypeToExpression(genotype, grammar);
        val = safeEvaluateExpr(exprStr);
        w(dim) = val;
    end
end

%% B) Genotip -> Fenotip (Expression) Dönüþümü
function exprStr = mapGenotypeToExpression(genotype, grammar)
    % Basit bir "codon mod k" yaklaþýmýyla, grammar kural seçimleri yapýlýr.
    % Grammar: 
    %   rules{1} = {'<expr>'}  (start symbol list)
    %   rules{2} = {'<expr><op><expr>','(<expr><op><expr>)','<number>'}
    %   rules{3} = {'+','-','*'}
    %   rules{4} = {'<digit>','<digit><digit>'} (örnek)
    %
    % Sýralý geniþletme (breadth-first) veya recursive approach.
    % Bu örnekte, kýsýtlý bir "depth" ve "maxExpansion" ayarlanabilir.

    % Start:
    currentStr = '<expr>';
    codonIndex = 1;
    maxExpansion = 30;  % sonsuz döngüyü engellemek adýna

    while contains(currentStr, '<') && maxExpansion > 0
        maxExpansion = maxExpansion - 1;

        % Soldan saða ilk non-terminal bul
        ntStart = strfind(currentStr, '<');
        if isempty(ntStart), break; end
        ntEnd   = strfind(currentStr, '>');
        ntEnd   = ntEnd(find(ntEnd>ntStart(1),1,'first'));  
        nonTerm = currentStr(ntStart(1):ntEnd);  % örn. '<expr>'

        % grammar.nonTerminals = {'<expr>','<op>','<number>'}
        % Hangisi olduðuna bakarak, kural setini seç
        ruleIndex = 0;
        if strcmp(nonTerm, '<expr>')
            ruleIndex = 2;
        elseif strcmp(nonTerm, '<op>')
            ruleIndex = 3;
        elseif strcmp(nonTerm, '<number>')
            ruleIndex = 4;
        else
            % Beklenmeyen non-terminal
            break;
        end

        possibleProductions = grammar.rules{ruleIndex};
        nProd = numel(possibleProductions);

        % codonIndex'i kullanarak seçim
        choice = genotype(codonIndex) + 1;  % 1..256
        prodIndex = mod(choice, nProd);
        if prodIndex == 0
            prodIndex = nProd; 
        end
        selectedProduction = possibleProductions{prodIndex};

        % Non-terminalin bulunduðu kýsým yerine selectedProduction koy
        currentStr = [ ...
            currentStr(1:ntStart(1)-1), ...
            selectedProduction, ...
            currentStr(ntEnd+1:end) ...
        ];

        % codonIndex'i arttýr
        codonIndex = codonIndex + 1;
        if codonIndex > length(genotype)
            % Genotype biterse, döngüyü sonlandýrabilir veya tekrardan sarmalayabilirsiniz
            codonIndex = 1; 
        end
    end

    % Son metinde <digit> varsa onlarý da basalým
    exprStr = replaceDigits(currentStr);
end

% <digit> -> 0..9 (basit)
function outStr = replaceDigits(inStr)
    % Her <digit> veya <digit><digit> vs. '0..9' ile deðiþtirebiliriz.
    % Basit yaklaþým:
    outStr = inStr;
    patternSingle = '<digit>';
    while contains(outStr, patternSingle)
        outStr = regexprep(outStr, patternSingle, num2str(randi([0 9]), '%d'), 'once');
    end
end

%% C) ifadenin güvenli þekilde eval edilmesi
function val = safeEvaluateExpr(exprStr)
    % Çok basit bir koruma ile eval
    % +, -, * ve sayýlar harici karakter olmamalý
    try
        % Süslü parantez, ; vb. injection engellemek için kontrol
        if ~isempty(regexp(exprStr,'[^0-9\+\-\*\(\) ]','once'))
            val = 0;
        else
            val = eval(exprStr);
        end
    catch
        val = 0;
    end
end

%% D) Turnuva Seçimi
function winner = tournamentSelectionGE(population, fitness, tSize)
    popSize = numel(population);
    best = randi(popSize);
    for i = 2:tSize
        r = randi(popSize);
        if fitness(r) < fitness(best)
            best = r;
        end
    end
    winner = population{best};
end

%% E) Crossover (Basit tek-nokta crossover, her dimension genotip için)
function child = crossoverGE(parent1, parent2, d)
    child.genotypes = cell(1,d);
    for dim = 1:d
        g1 = parent1.genotypes{dim};
        g2 = parent2.genotypes{dim};
        point = randi(length(g1));  % Tek nokta
        c = [g1(1:point), g2(point+1:end)];
        child.genotypes{dim} = c;
    end
end

%% F) Mutasyon (Her genotipte küçük olasýlýkla rastgele bit deðiþimi)
function individual = mutateGE(ind, d)
    for dim = 1:d
        genotype = ind.genotypes{dim};
        for i = 1:length(genotype)
            if rand < 0.02
                genotype(i) = randi([0 255]);
            end
        end
        ind.genotypes{dim} = genotype;
    end
    individual = ind;
end
