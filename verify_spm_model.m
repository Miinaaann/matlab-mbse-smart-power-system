function report = verify_spm_model()
% VERIFY_SPM_MODEL Audit menyeluruh paket model MATLAB System Composer Kelompok 06.
% Menguji 5 sumbu utama:
%   1. Completeness (12 SN, 6 OR, 54 SR, 54 TC, 8 F, 25 sub-F, 20 P, 6 sub-P, 7 EXT, 8 ICD IF)
%   2. Consistency (Port bertipe, konektor, BOM K1 = Rp349.000, Cloud = Rp255.053, Creepage/Isolasi)
%   3. Allocation (ALC-01: 28 R + 61 S = 89 alokasi, 0 capability gap, 0 idle component)
%   4. Traceability (4 arah penuh Derive / Implement / Allocates / Verify, 0 orphan)
%   5. Architecture Views (>= 4 View aktif & non-kosong)

    modelDir = fileparts(mfilename('fullpath'));
    if ~isempty(modelDir)
        oldDir = pwd;
        cleanupDir = onCleanup(@() cd(oldDir)); %#ok<NASGU>
        cd(modelDir);
        addpath(modelDir);
    end

    fprintf('================================================================\n');
    fprintf('  AUDIT MODEL MBSE MATLAB SYSTEM COMPOSER - KELOMPOK 06\n');
    fprintf('================================================================\n');

    % Muat semua model, profil, dictionary, allocation, dan requirements
    prof = systemcomposer.profile.Profile.load('SPM_Profile');
    dict = systemcomposer.openDictionary('SPM_Interfaces.sldd');
    mf   = systemcomposer.loadModel('SPM_Functional');
    mp   = systemcomposer.loadModel('SPM_Physical');
    aset = systemcomposer.allocation.load('SPM_Allocation');
    rs   = slreq.load('SPM_Requirements.slreqx');

    % Muat semua berkas LinkSet (.slmx) yang tersedia di folder model
    slmxFiles = dir(fullfile(pwd, '*.slmx'));
    for k = 1:numel(slmxFiles)
        slreq.load(fullfile(pwd, slmxFiles(k).name));
    end

    %% 1. AUDIT COMPLETENESS STRUKTUR & PROFIL
    fprintf('[1/5] Memeriksa kelengkapan struktur (Completeness)...\n');

    reqStereotypes = {'SPMElement','HardwareComponent','Sensor','Actuator', ...
        'EmbeddedSoftware','CloudService','ExternalEntity','FunctionalBlock', ...
        'SPMInterfaceMeta','FunctionalAllocation','Allocates'};
    for k = 1:numel(reqStereotypes)
        assert(~isempty(prof.getStereotype(reqStereotypes{k})), ...
            'Stereotype hilang di SPM_Profile.xml: %s', reqStereotypes{k});
    end

    % Antarmuka ICD wajib IF-01..IF-08 + internal + 4 media
    expectedIF = {'IF_01_AC_220V','IF_02_UART_Opto_9600','IF_03_GPIO_Opto_PowerLoss', ...
        'IF_04_I2C_RTC_LCD_GPIO','IF_05_MQTT_TLS_8883','IF_06_NTP_UDP_123', ...
        'IF_07_HTTPS_TLS13_WSS','IF_08_HMI_LCD_SoftAP'};
    ifNames = dict.getInterfaceNames();
    for k = 1:numel(expectedIF)
        assert(any(strcmp(ifNames, expectedIF{k})), ...
            'Antarmuka ICD hilang di SPM_Interfaces.sldd: %s', expectedIF{k});
        ifaceObj = dict.getInterface(expectedIF{k});
        assert(ifaceObj.hasStereotype('SPM_Profile.SPMInterfaceMeta'), ...
            'Antarmuka %s belum memiliki stereotype SPMInterfaceMeta', expectedIF{k});
    end

    % Model Fungsional: 7 EXT + 1 SYS + 8 F + 25 sub-F
    funcRootComps = mf.Architecture.Components;
    funcExt = funcRootComps(arrayfun(@(c) startsWith(c.Name, 'EXT'), funcRootComps));
    funcSys = mf.Architecture.getComponent('SYS_FunctionalArchitecture');
    assert(numel(funcExt) == 7, 'Harus ada 7 EXT di SPM_Functional, ditemukan %d', numel(funcExt));
    assert(~isempty(funcSys), 'SYS_FunctionalArchitecture tidak ditemukan');

    mainFuncs = funcSys.Architecture.Components;
    assert(numel(mainFuncs) == 8, 'Harus ada 8 fungsi utama F1..F8, ditemukan %d', numel(mainFuncs));

    subFuncList = systemcomposer.arch.Component.empty();
    for k = 1:numel(mainFuncs)
        children = mainFuncs(k).Architecture.Components;
        subFuncList = [subFuncList, children]; %#ok<AGROW>
    end
    assert(numel(subFuncList) == 25, 'Harus ada 25 sub-fungsi F1.1..F8.4, ditemukan %d', numel(subFuncList));

    % Model Fisik: 7 EXT + 1 SYS + 2 Subsistem + 20 P + 6 sub-P
    physRootComps = mp.Architecture.Components;
    physExt = physRootComps(arrayfun(@(c) startsWith(c.Name, 'EXT'), physRootComps));
    physSys = mp.Architecture.getComponent('SYS_SmartPowerSystem');
    assert(numel(physExt) == 7, 'Harus ada 7 EXT di SPM_Physical, ditemukan %d', numel(physExt));
    assert(~isempty(physSys), 'SYS_SmartPowerSystem tidak ditemukan');

    s1 = physSys.Architecture.getComponent('S1_UnitKamarEdge');
    s2 = physSys.Architecture.getComponent('S2_SubsistemCloud');
    assert(~isempty(s1) && ~isempty(s2), 'Subsistem S1 atau S2 hilang di SPM_Physical');

    s1Comps = s1.Architecture.Components;
    s2Comps = s2.Architecture.Components;
    assert(numel(s1Comps) == 14, 'S1 harus memiliki 14 komponen P01..P14, ditemukan %d', numel(s1Comps));
    assert(numel(s2Comps) == 6,  'S2 harus memiliki 6 komponen P15..P20, ditemukan %d', numel(s2Comps));
    physTopComps = [s1Comps, s2Comps];

    p02 = s1.Architecture.getComponent('P02_IsolatedSMPSPowerLoss');
    p05 = s1.Architecture.getComponent('P05_MCUPlatformESP32S3');
    assert(numel(p02.Architecture.Components) == 2, 'P02 harus memiliki 2 subkomponen (P02.1, P02.2)');
    assert(numel(p05.Architecture.Components) == 4, 'P05 harus memiliki 4 subkomponen (P05.1..P05.4)');

    fprintf('      OK: 8 F, 25 sub-F, 2 S, 20 P, 6 sub-P, 7 EXT, 8 ICD IF terverifikasi.\n');

    %% 2. AUDIT CONSISTENCY (PORTS, INTERFACES, TCO BOM, KESELAMATAN, PARSIMONY)
    fprintf('[2/5] Memeriksa konsistensi port, antarmuka, BOM TCO, keselamatan & parsimony...\n');

    % Traverse seluruh hierarki fungsional & fisik: 0 port tak tersambung & 0 port tak bertipe
    modelsChk = {mf, mp};
    modelNamesChk = {'SPM_Functional', 'SPM_Physical'};
    for mIdx = 1:2
        stack = {{modelsChk{mIdx}.Architecture, modelNamesChk{mIdx}}};
        while ~isempty(stack)
            item = stack{end}; stack(end) = [];
            curArch = item{1}; curPath = item{2};
            if ~strcmp(curPath, modelNamesChk{mIdx})
                for ap = curArch.Ports
                    assert(~isempty(ap.Connectors), 'Port arsitektur tak tersambung: %s.%s', curPath, ap.Name);
                    assert(~isempty(ap.Interface),  'Port arsitektur belum bertipe: %s.%s', curPath, ap.Name);
                end
            end
            for cc = curArch.Components
                for cp = cc.Ports
                    assert(~isempty(cp.Connectors), 'Port komponen tak tersambung: %s/%s.%s', curPath, cc.Name, cp.Name);
                    assert(~isempty(cp.Interface),  'Port komponen belum bertipe: %s/%s.%s', curPath, cc.Name, cp.Name);
                end
                if ~isempty(cc.Architecture.Components)
                    stack{end+1} = {cc.Architecture, [curPath '/' cc.Name]}; %#ok<AGROW>
                end
            end
        end
    end

    % Audit parameter antarmuka (freq_hz, checksum, carry_over_kwh, billing_cycle_id) & konektivitas lintas subsistem
    if02Dict = dict.getInterface('IF_02_UART_Opto_9600');
    if05Dict = dict.getInterface('IF_05_MQTT_TLS_8883');
    ifRtosDict = dict.getInterface('IF_INT_Edge_RTOS_Data');
    assert(~isempty(if02Dict.getElement('freq_hz')), 'Elemen freq_hz hilang di IF_02_UART_Opto_9600');
    assert(~isempty(if02Dict.getElement('checksum_valid')), 'Elemen checksum_valid hilang di IF_02_UART_Opto_9600');
    assert(isempty(if02Dict.getElement('cos_phi')), 'cos_phi tidak berasal langsung dari BL0942 pada IF_02; dihitung firmware di IF_INT_Edge_RTOS_Data');
    assert(~isempty(ifRtosDict.getElement('freq_hz')), 'Elemen freq_hz hilang di IF_INT_Edge_RTOS_Data');
    assert(~isempty(ifRtosDict.getElement('cos_phi')), 'Elemen cos_phi hasil hitung firmware hilang di IF_INT_Edge_RTOS_Data');
    assert(~isempty(if05Dict.getElement('carry_over_kwh')) && ~isempty(if05Dict.getElement('billing_cycle_id')), ...
        'Elemen carry_over_kwh/billing_cycle_id hilang di IF_05_MQTT_TLS_8883');
    assert(~isempty(ifRtosDict.getElement('carry_over_kwh')) && ~isempty(ifRtosDict.getElement('billing_cycle_id')), ...
        'Elemen carry_over_kwh/billing_cycle_id hilang di IF_INT_Edge_RTOS_Data');
    assert(hasConn(funcSys.Architecture, 'F1_UkurValidasiListrik', 'F8_KomisioningDiagnostikSiklusHidup', 'SealProt_Out', 'SealProt_In'), ...
        'Koneksi material F1 -> F8 hilang di SPM_Functional');
    assert(hasConn(mf.Architecture, 'EXT06_ServerNTPPublik', 'EXT07_JaringanWiFiISPGedung', 'DF08_NTP_Out', 'DF08_NTP_In'), ...
        'Rute EXT-06 -> EXT-07 hilang di SPM_Functional');
    assert(hasConn(mp.Architecture, 'EXT06_ServerNTPPublik', 'EXT07_JaringanWiFiISPGedung', 'IF06_NTP_Out', 'IF06_NTP_In'), ...
        'Rute EXT-06 -> EXT-07 hilang di SPM_Physical');
    assert(hasConn(mp.Architecture, 'EXT03_TeknisiLapangan', 'SYS_SmartPowerSystem', 'IF08_Btn_Out', 'IF08_Btn_In') && ...
           hasConn(s1.Architecture, 'P08_MeteringAcquisitionTask', 'P03_ACMeteringSensorBL0942', 'IF02_Req_Out', 'IF02_Req_In') && ...
           hasConn(s1.Architecture, 'P08_MeteringAcquisitionTask', 'P14_DiagnosticsLocalLCDManager', 'RealTimeLCD_Out', 'RealTimeLCD_In') && ...
           hasConn(s2.Architecture, 'P18_RBACAuthRESTWSServer', 'P19_TimescalePostgreSQLDB', 'AuditLog_Out', 'AuditLog_In'), ...
        'Koneksi fisik lintas subsistem (EXT03->P07, P08->P03, P08->P14, P18->P19) belum lengkap');

    % Audit Parsimony & Konsistensi Arsitektur
    p15 = s2.Architecture.getComponent('P15_MQTTBrokerEMQX');
    p15If05 = p15.Ports(arrayfun(@(p) strcmp(p.Interface.Name, 'IF_05_MQTT_TLS_8883'), p15.Ports));
    assert(numel(p15If05) == 2, 'P15 harus punya tepat 2 port IF-05 (Rx/Tx tunggal via EXT-07), ditemukan %d', numel(p15If05));
    assert(~hasConn(physSys.Architecture, 'S1_UnitKamarEdge', 'S2_SubsistemCloud') && ...
           ~hasConn(physSys.Architecture, 'S2_SubsistemCloud', 'S1_UnitKamarEdge'), ...
        'Jalur ganda terlarang: S1 dan S2 tidak boleh membypass EXT-07');

    p053 = p05.Architecture.getComponent('P05_3_WiFi24GHzSTASoftAP');
    assert(hasPortIf(p053, 'IF_05_MQTT_TLS_8883') && hasPortIf(p053, 'IF_06_NTP_UDP_123') && ...
           hasPortIf(p053, 'IF_08_HMI_LCD_SoftAP'), 'P05.3 harus merutekan IF-05, IF-06, dan IF-08');
    assert(hasConn(s1.Architecture, 'P05_MCUPlatformESP32S3', 'P12_PersistenceFIFOMQTTSync', 'WDT_Reset_Out', 'WDT_Reset_In'), ...
        'Koneksi pemulihan WDT P05.4 -> P12 hilang (SR-47)');
    assert(hasConn(s1.Architecture, 'P01_InputSurgeFuseEnclosure', 'P07_LocalDisplayProtectedHMI', 'IF08_SealProt_Out', 'IF08_SealProt_In'), ...
        'Koneksi proteksi segel P01 -> P07 hilang (SR-46 / N2-01)');
    assert(hasConn(s2.Architecture, 'P16_TelemetryIngestionReconcile', 'P18_RBACAuthRESTWSServer', 'AlertAPI_Out', 'AlertIngest_In'), ...
        'Koneksi alarm prioritas tinggi P16 -> P18 hilang (SR-08)');

    % Validasi numerik TCO BOM K1 per komponen & parameter keselamatan SR-19 / SR-34
    expectedCosts = containers.Map( ...
        {'P01','P02','P03','P04','P05','P06','P07','P15','P16','P17','P18','P19','P20'}, ...
        {101000, 50000, 38000, 24000, 62000, 32000, 42000, 45000, 40000, 45000, 40000, 55053, 30000});
    edgeBomTotal  = 0;
    cloudCostTotal = 0;
    for k = 1:numel(s1Comps)
        cId = readStringProp(s1Comps(k), 'SPM_Profile.SPMElement.ElementID');
        cVal = readNumericProp(s1Comps(k), 'UnitCostIDR');
        if isKey(expectedCosts, cId)
            assert(abs(cVal - expectedCosts(cId)) < 1e-6, ...
                'UnitCostIDR %s tidak konsisten (wajib Rp%.0f, terukur Rp%.0f)', cId, expectedCosts(cId), cVal);
        end
        edgeBomTotal = edgeBomTotal + cVal;
    end
    for k = 1:numel(s2Comps)
        cId = readStringProp(s2Comps(k), 'SPM_Profile.SPMElement.ElementID');
        cVal = readNumericProp(s2Comps(k), 'UnitCostIDR');
        if isKey(expectedCosts, cId)
            assert(abs(cVal - expectedCosts(cId)) < 1e-6, ...
                'UnitCostIDR %s tidak konsisten (wajib Rp%.0f, terukur Rp%.0f)', cId, expectedCosts(cId), cVal);
        end
        cloudCostTotal = cloudCostTotal + cVal;
    end
    assert(abs(edgeBomTotal - 349000) < 1e-6, ...
        'Total BOM S1 P01..P14 harus Rp349.000 sesuai K1, terukur Rp%.0f', edgeBomTotal);
    assert(abs(cloudCostTotal - 255053) < 1e-6, ...
        'Total porsi Cloud S2 P15..P20 harus Rp255.053 sesuai K1, terukur Rp%.0f', cloudCostTotal);

    p01 = s1.Architecture.getComponent('P01_InputSurgeFuseEnclosure');
    p03 = s1.Architecture.getComponent('P03_ACMeteringSensorBL0942');
    p04 = s1.Architecture.getComponent('P04_PowerRelayActuatorHF115F');
    assert(readNumericProp(p01, 'CreepageMM') >= 6.0, 'P01 CreepageMM < 6.0 mm (SR-34)');
    assert(readNumericProp(p03, 'IsolationVAC') >= 2500, 'P03 IsolationVAC < 2500 VAC (SR-34)');
    assert(readNumericProp(p04, 'IsolationVAC') >= 5000, 'P04 IsolationVAC < 5000 VAC (ADR-0004)');
    assert(abs(readNumericProp(p04, 'CreepageMM') - 10.0) < 1e-6, 'P04 CreepageMM harus 10.0 mm (ADR-0004)');

    p022 = p02.Architecture.getComponent('P02_2_HoldUpPowerLossISR');
    assert(~isempty(p022), 'Subkomponen P02.2 hilang di P02');
    assert(readNumericProp(p02, 'MaxCurrentA') <= 1.0, 'P02 MaxCurrentA harus sesuai rating HLK-PM01 (<= 1.0 A)');
    assert(readNumericProp(p05, 'CreepageMM') == 0, 'P05 berada pada zona LV sehingga CreepageMM == 0');
    assert(readNumericProp(p022, 'IsolationVAC') == 0, 'P02.2 berada pada zona LV sekunder (IsolationVAC == 0)');

    for k = 1:numel(mainFuncs)
        parentReqs = parseSrIdTokens(readStringProp(mainFuncs(k), 'SPM_Profile.FunctionalBlock.RequirementIDs'));
        childComps = mainFuncs(k).Architecture.Components;
        childReqs = string.empty(1, 0);
        for j = 1:numel(childComps)
            childReqs = [childReqs, parseSrIdTokens(readStringProp(childComps(j), 'SPM_Profile.FunctionalBlock.RequirementIDs'))]; %#ok<AGROW>
        end
        childReqs = reshape(unique(childReqs), 1, []);
        assert(isequal(parentReqs, childReqs), ...
            'RequirementIDs induk %s tidak sama dengan union sub-fungsi', mainFuncs(k).Name);
    end

    fprintf('      OK: 0 unconnected/untyped port, jalur tunggal IF-05 & P05 valid, BOM S1 = Rp%.0f, Cloud S2 = Rp%.0f.\n', ...
        edgeBomTotal, cloudCostTotal);

    %% 3. AUDIT ALLOCATION SET (ALC-01: 28 R + 61 S = 89 ALOKASI)
    fprintf('[3/5] Memeriksa Allocation Set SPM_Allocation.mldatx (ALC-01)...\n');

    scen = aset.getScenario('ALC_01_Konsep_K1');
    assert(~isempty(scen), 'Skenario ALC_01_Konsep_K1 tidak ditemukan di SPM_Allocation.mldatx');
    allocs = scen.Allocations;
    assert(numel(allocs) == 89, 'Total alokasi ALC-01 harus tepat 89 (28 R + 61 S), ditemukan %d', numel(allocs));

    countR = 0;
    countS = 0;
    for k = 1:numel(allocs)
        roleVal = readStringProp(allocs(k), 'SPM_Profile.FunctionalAllocation.Role');
        if strcmp(roleVal, 'R')
            countR = countR + 1;
        elseif strcmp(roleVal, 'S')
            countS = countS + 1;
        else
            error('Nilai Role alokasi tidak valid: %s', roleVal);
        end
    end
    assert(countR == 28 && countS == 61, ...
        'Distribusi R/S harus 28 R + 61 S, ditemukan %d R + %d S', countR, countS);

    % 0 capability gap: setiap 25 sub-fungsi punya >= 1 target dengan Role == 'R'
    for k = 1:numel(subFuncList)
        tgts = scen.getAllocatedTo(subFuncList(k));
        assert(~isempty(tgts), 'Capability gap: sub-fungsi %s tidak memiliki komponen target', subFuncList(k).Name);
        hasR = false;
        for j = 1:numel(tgts)
            al = scen.getAllocation(subFuncList(k), tgts(j));
            if strcmp(readStringProp(al, 'SPM_Profile.FunctionalAllocation.Role'), 'R')
                hasR = true;
                break;
            end
        end
        assert(hasR, 'Capability gap: sub-fungsi %s belum memiliki komponen Responsible (R)', subFuncList(k).Name);
    end

    % 0 idle component: setiap 20 komponen P01..P20 punya >= 1 alokasi masuk
    for k = 1:numel(physTopComps)
        srcs = scen.getAllocatedFrom(physTopComps(k));
        assert(~isempty(srcs), 'Idle component: %s tidak memiliki alokasi fungsi', physTopComps(k).Name);
    end

    fprintf('      OK: 89 alokasi terverifikasi (%d R + %d S), 0 capability gap, 0 idle component.\n', countR, countS);

    %% 4. AUDIT REQUIREMENTS TRACEABILITY (12 SN, 6 OR, 54 SR, 54 TC)
    fprintf('[4/5] Memeriksa traceability Requirements Toolbox (0 Orphan)...\n');

    allReqs = rs.find('Type', 'Requirement');
    snReqs = allReqs(arrayfun(@(r) startsWith(string(r.Id), "SN-"), allReqs));
    orReqs = allReqs(arrayfun(@(r) startsWith(string(r.Id), "OR-"), allReqs));
    srReqs = allReqs(arrayfun(@(r) startsWith(string(r.Id), "SR-"), allReqs));
    tcReqs = allReqs(arrayfun(@(r) startsWith(string(r.Id), "TC-"), allReqs));

    assert(numel(snReqs) == 12, 'Harus ada 12 SN, ditemukan %d', numel(snReqs));
    assert(numel(orReqs) == 6,  'Harus ada 6 OR, ditemukan %d', numel(orReqs));
    assert(numel(srReqs) == 54, 'Harus ada 54 SR, ditemukan %d', numel(srReqs));
    assert(numel(tcReqs) == 54, 'Harus ada 54 TC, ditemukan %d', numel(tcReqs));

    % Cek SN: wajib punya incoming Derive dari OR
    for k = 1:numel(snReqs)
        inL = snReqs(k).inLinks();
        assert(any(arrayfun(@(l) strcmp(l.Type, 'Derive'), inL)), ...
            'Orphan SN: %s tidak memiliki penurunan ke OR', snReqs(k).Id);
    end

    % Cek OR: wajib punya outgoing Derive -> SN dan incoming Derive <- SR
    for k = 1:numel(orReqs)
        outL = orReqs(k).outLinks();
        inL  = orReqs(k).inLinks();
        assert(any(arrayfun(@(l) strcmp(l.Type, 'Derive'), outL)), ...
            'Orphan OR (atas): %s tidak tertaut ke SN', orReqs(k).Id);
        assert(any(arrayfun(@(l) strcmp(l.Type, 'Derive'), inL)), ...
            'Orphan OR (bawah): %s tidak memiliki SR turunan', orReqs(k).Id);
    end

    % Cek SR: Derive->OR, Implement<-Physical, Allocates<-Functional, Verify<-TC
    for k = 1:numel(srReqs)
        outL = srReqs(k).outLinks();
        inL  = srReqs(k).inLinks();
        hasDer = any(arrayfun(@(l) strcmp(l.Type, 'Derive'), outL));
        hasImp = any(arrayfun(@(l) strcmp(l.Type, 'Implement'), inL));
        hasAlc = any(arrayfun(@(l) contains(string(l.Type), "Allocates"), inL));
        hasVer = any(arrayfun(@(l) strcmp(l.Type, 'Verify'), inL));
        assert(hasDer, 'SR tanpa induk OR (Derive): %s', srReqs(k).Id);
        assert(hasImp, 'SR tanpa implementasi komponen fisik (Implement): %s', srReqs(k).Id);
        assert(hasAlc, 'SR tanpa alokasi fungsi (Allocates): %s', srReqs(k).Id);
        assert(hasVer, 'SR tanpa kasus uji (Verify): %s', srReqs(k).Id);
    end

    % Cek TC: outgoing Verify->SR dan incoming Verify<-verify_spm_model.m
    for k = 1:numel(tcReqs)
        outL = tcReqs(k).outLinks();
        inL  = tcReqs(k).inLinks();
        assert(any(arrayfun(@(l) strcmp(l.Type, 'Verify'), outL)), ...
            'TC tidak menautkan SR target: %s', tcReqs(k).Id);
        assert(any(arrayfun(@(l) strcmp(l.Type, 'Verify'), inL)), ...
            'TC belum tertaut ke skrip verifikasi verify_spm_model.m: %s', tcReqs(k).Id);
    end

    % Audit eksplisit implementasi keselamatan isolasi galvanis (P03 & P04 -> SR-19, SR-34)
    s1Arch  = mp.Architecture.getComponent('SYS_SmartPowerSystem').Architecture.getComponent('S1_UnitKamarEdge').Architecture;
    p03Comp = s1Arch.getComponent('P03_ACMeteringSensorBL0942');
    p04Comp = s1Arch.getComponent('P04_PowerRelayActuatorHF115F');
    for reqPair = {'SR-19', 'SR-34'}
        assert(hasImplementLink(p03Comp, reqPair{1}) && hasImplementLink(p04Comp, reqPair{1}), ...
            'Tautan keselamatan isolasi hilang: %s wajib punya link Implement dari P03 dan P04', reqPair{1});
    end

    fprintf('      OK: 12 SN, 6 OR, 54 SR, 54 TC tertaut utuh 4 arah (0 orphan).\n');

    %% 5. AUDIT ARCHITECTURE VIEWS (TEPAT 5 VIEW TERKELOMPOK & 13 EKSPOR DIAGRAM)
    fprintf('[5/5] Memeriksa Architecture Views terkelompok & ekspor diagram...\n');

    vFunc = mf.Views;
    vPhys = mp.Views;
    totalViews = numel(vFunc) + numel(vPhys);
    assert(totalViews == 5, 'Harus ada tepat 5 Architecture Views, ditemukan %d', totalViews);

    expectedViewSpec = containers.Map( ...
        {'V1_Functional_4_Swimlane','V2_Physical_System_Hierarchy', ...
         'V3_HV_LV_Galvanic_Isolation','V4_Spotlight_Cutoff_ClosedLoop','V5_SPOF_Critical_Components'}, ...
        {[4 25], [5 20], [3 10], [2 17], [3 11]});

    for k = 1:numel(vFunc)
        vFunc(k).runQuery();
        sgCnt = numel(vFunc(k).Root.SubGroups);
        cnt   = countViewElements(vFunc(k).Root);
        assert(cnt > 0, 'View fungsional %s kosong (0 elemen)', vFunc(k).Name);
        if isKey(expectedViewSpec, vFunc(k).Name)
            expPair = expectedViewSpec(vFunc(k).Name);
            assert(sgCnt == expPair(1) && cnt == expPair(2), ...
                'View %s harus punya %d SubGroup & %d elemen, terukur %d SG / %d el', ...
                vFunc(k).Name, expPair(1), expPair(2), sgCnt, cnt);
        end
        fprintf('      View Fungsional [%s]: %d SubGroup, %d elemen\n', vFunc(k).Name, sgCnt, cnt);
    end
    for k = 1:numel(vPhys)
        vPhys(k).runQuery();
        sgCnt = numel(vPhys(k).Root.SubGroups);
        cnt   = countViewElements(vPhys(k).Root);
        assert(cnt > 0, 'View fisik %s kosong (0 elemen)', vPhys(k).Name);
        if isKey(expectedViewSpec, vPhys(k).Name)
            expPair = expectedViewSpec(vPhys(k).Name);
            assert(sgCnt == expPair(1) && cnt == expPair(2), ...
                'View %s harus punya %d SubGroup & %d elemen, terukur %d SG / %d el', ...
                vPhys(k).Name, expPair(1), expPair(2), sgCnt, cnt);
        end
        fprintf('      View Fisik      [%s]: %d SubGroup, %d elemen\n', vPhys(k).Name, sgCnt, cnt);
    end

    expDir = fullfile(fileparts(mfilename('fullpath')), 'exports');
    expectedExports = { ...
        '01_SPM_Functional_Context_Root.png', ...
        '02_SPM_Functional_F1_to_F8.png', ...
        '03_SPM_Physical_Context_Root.png', ...
        '04_SPM_Physical_System_Hierarchy.png', ...
        '05_SPM_Physical_S1_UnitKamarEdge.png', ...
        '06_SPM_Physical_S2_SubsistemCloud.png', ...
        '07_SPM_Physical_P02_SMPS_PowerLoss.png', ...
        '08_SPM_Physical_P05_ESP32S3_Internals.png', ...
        'View_V1_Functional_4_Swimlane.svg', ...
        'View_V2_Physical_System_Hierarchy.svg', ...
        'View_V3_HV_LV_Galvanic_Isolation.svg', ...
        'View_V4_Spotlight_Cutoff_ClosedLoop.svg', ...
        'View_V5_SPOF_Critical_Components.svg' ...
    };
    for k = 1:numel(expectedExports)
        fInfo = dir(fullfile(expDir, expectedExports{k}));
        assert(~isempty(fInfo) && fInfo(1).bytes > 0, ...
            'Berkas ekspor diagram hilang atau kosong di exports/: %s', expectedExports{k});
    end
    fprintf('      OK: 13 berkas ekspor diagram (8 PNG + 5 SVG View) terverifikasi non-kosong.\n');

    % Eksekusi blok jangkar uji TC-01..TC-49
    runTestCaseAnchorChecks(mf, mp, aset, rs);

    fprintf('================================================================\n');
    fprintf('  ALL VERIFICATION CHECKS PASSED (100%% CONSISTENT, 0 ORPHAN)\n');
    fprintf('================================================================\n');

    report = struct( ...
        'SN', numel(snReqs), 'OR', numel(orReqs), 'SR', numel(srReqs), 'TC', numel(tcReqs), ...
        'Functions', numel(mainFuncs), 'SubFunctions', numel(subFuncList), ...
        'PhysicalComponents', numel(physTopComps), 'AllocationsR', countR, 'AllocationsS', countS, ...
        'ViewsTotal', totalViews, 'EdgeBOM_IDR', edgeBomTotal, 'Cloud3Yr_IDR', cloudCostTotal);

    if ~usejava('desktop')
        closeHeadlessSession();
    end
end

function val = readNumericProp(elem, propShortName)
    props = elem.getStereotypeProperties();
    suffix = ['.' propShortName];
    for k = 1:numel(props)
        if endsWith(props{k}, suffix)
            raw = elem.getEvaluatedPropertyValue(props{k});
            if ischar(raw) || isstring(raw)
                val = str2double(erase(string(raw), "'"));
            else
                val = double(raw);
            end
            return;
        end
    end
    error('Properti numerik %s tidak ditemukan pada %s', propShortName, elem.Name);
end

function val = readStringProp(elem, fqn)
    raw = elem.getPropertyValue(fqn);
    val = char(strtrim(erase(string(raw), "'")));
end

function total = countViewElements(grp)
    total = numel(grp.Elements);
    sgs = grp.SubGroups;
    for k = 1:numel(sgs)
        total = total + countViewElements(sgs(k));
    end
end

function tf = hasPortIf(comp, ifName)
    tf = false;
    pts = comp.Ports;
    for k = 1:numel(pts)
        if ~isempty(pts(k).Interface) && strcmp(pts(k).Interface.Name, ifName)
            tf = true;
            return;
        end
    end
end

function tf = hasConn(arch, srcName, dstName, srcPortName, dstPortName)
    tf = false;
    conns = arch.Connectors;
    for k = 1:numel(conns)
        pts = conns(k).Ports;
        if isempty(pts), continue; end
        if nargin >= 5
            hasSrc = any(arrayfun(@(p) strcmp(p.Parent.Name, srcName) && strcmp(p.Name, srcPortName), pts));
            hasDst = any(arrayfun(@(p) strcmp(p.Parent.Name, dstName) && strcmp(p.Name, dstPortName), pts));
            if hasSrc && hasDst
                tf = true;
                return;
            end
        else
            pNames = arrayfun(@(p) string(p.Parent.Name), pts);
            if any(pNames == srcName) && any(pNames == dstName)
                tf = true;
                return;
            end
        end
    end
end

function tf = hasAllocRole(scen, sysF, mainFName, subFName, physComp, expRole)
    tf = false;
    mfComp = sysF.Architecture.getComponent(mainFName);
    if isempty(mfComp), return; end
    sfComp = mfComp.Architecture.getComponent(subFName);
    if isempty(sfComp), return; end
    al = scen.getAllocation(sfComp, physComp);
    if isempty(al), return; end
    tf = strcmp(readStringProp(al, 'SPM_Profile.FunctionalAllocation.Role'), expRole);
end

function runTestCaseAnchorChecks(mf, mp, aset, rs)
    % Penanda baris tetap untuk penautan slreq.createTextRange (54 TC: TC-01..TC-49)
    sysF = mf.Architecture.getComponent('SYS_FunctionalArchitecture');
    sysP = mp.Architecture.getComponent('SYS_SmartPowerSystem');
    s1   = sysP.Architecture.getComponent('S1_UnitKamarEdge');
    s2   = sysP.Architecture.getComponent('S2_SubsistemCloud');
    scen = aset.getScenario('ALC_01_Konsep_K1');
    assert(~isempty(sysF) && ~isempty(s1) && ~isempty(s2) && ~isempty(scen) && ~isempty(rs));

    p01 = s1.Architecture.getComponent('P01_InputSurgeFuseEnclosure');
    p02 = s1.Architecture.getComponent('P02_IsolatedSMPSPowerLoss');
    p03 = s1.Architecture.getComponent('P03_ACMeteringSensorBL0942');
    p04 = s1.Architecture.getComponent('P04_PowerRelayActuatorHF115F');
    p05 = s1.Architecture.getComponent('P05_MCUPlatformESP32S3');
    p06 = s1.Architecture.getComponent('P06_BatteryBackedRTC_DS3231');
    p07 = s1.Architecture.getComponent('P07_LocalDisplayProtectedHMI');
    p08 = s1.Architecture.getComponent('P08_MeteringAcquisitionTask');
    p09 = s1.Architecture.getComponent('P09_EnergyCycleCostTimeEngine');
    p10 = s1.Architecture.getComponent('P10_OverloadClosedLoopEngine');
    p11 = s1.Architecture.getComponent('P11_SecurityIdempotencyFailSafe');
    p12 = s1.Architecture.getComponent('P12_PersistenceFIFOMQTTSync');
    p13 = s1.Architecture.getComponent('P13_CommissioningOTARollbackMgr');
    p14 = s1.Architecture.getComponent('P14_DiagnosticsLocalLCDManager');
    p15 = s2.Architecture.getComponent('P15_MQTTBrokerEMQX');
    p16 = s2.Architecture.getComponent('P16_TelemetryIngestionReconcile');
    p17 = s2.Architecture.getComponent('P17_BillingTariffVacantGraceEngine');
    p18 = s2.Architecture.getComponent('P18_RBACAuthRESTWSServer');
    p19 = s2.Architecture.getComponent('P19_TimescalePostgreSQLDB');
    p20 = s2.Architecture.getComponent('P20_WebDashboardUI');

%% TC-01
    assert(hasConn(s1.Architecture, p03.Name, p08.Name, 'IF02_UART_Out', 'IF02_UART_In') && hasAllocRole(scen, sysF, 'F1_UkurValidasiListrik', 'F1_1_UkurBesaranListrik', p03, 'R'));
%% TC-02
    assert(hasConn(s1.Architecture, p08.Name, p09.Name, 'ValidVIP_Out', 'ValidVIP_In') && hasAllocRole(scen, sysF, 'F3_HitungEnergiBiayaWaktu', 'F3_1_AkumulasiEnergiTutupSiklus', p09, 'R'));
%% TC-03
    assert(hasConn(s1.Architecture, p06.Name, p09.Name) && hasConn(s1.Architecture, p09.Name, p12.Name, 'KwhCost_Out', 'KwhCost_In'));
%% TC-04
    assert(hasConn(s1.Architecture, p14.Name, p07.Name, 'IF04_LCD_Out', 'IF04_LCD_In') && hasPortIf(p07, 'IF_08_HMI_LCD_SoftAP'));
%% TC-05
    assert(hasPortIf(p14, 'IF_04_I2C_RTC_LCD_GPIO') && hasAllocRole(scen, sysF, 'F5_SajikanInfoPeringatanLokal', 'F5_1_TampilParameterAutoPaging', p14, 'R'));
%% TC-06
    assert(hasConn(s1.Architecture, p12.Name, p05.Name, 'IF05_EdgeTx_Out', 'IF05_EdgeTx_In') && hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_2_TukarDataSanggaLuring72Jam', p12, 'R'));
%% TC-07
    assert(hasConn(s2.Architecture, p17.Name, p16.Name, 'CmdIssue_Out', 'CmdExpect_In') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_2_KelolaTagihanTenggangKomp', p17, 'R'));
%% TC-08
    assert(hasConn(s1.Architecture, p10.Name, p04.Name, 'IF03_TripOpto_Out', 'IF03_Trip_In') && hasConn(s1.Architecture, p08.Name, p10.Name, 'ValidIP_Out', 'ValidIP_In') && hasConn(s2.Architecture, p16.Name, p18.Name, 'AlertAPI_Out', 'AlertIngest_In'));
%% TC-09
    assert(hasConn(s1.Architecture, p11.Name, p04.Name, 'IF03_AuthOpto_Out', 'IF03_Auth_In') && hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_1_SimpanDataStatusPersisten', p12, 'R'));
%% TC-10
    assert(hasConn(s1.Architecture, p12.Name, p14.Name, 'NetLCD_Out', 'NetLCD_In') && hasAllocRole(scen, sysF, 'F5_SajikanInfoPeringatanLokal', 'F5_2_TampilStatusTenggangAlarm', p14, 'R'));
%% TC-11
    assert(hasConn(s1.Architecture, p02.Name, p12.Name, 'IF03_PwrLoss_Out', 'IF03_PwrLoss_In') && ~isempty(p02.Architecture.getComponent('P02_2_HoldUpPowerLossISR')));
%% TC-12
    assert(readNumericProp(p04, 'MaxCurrentA') >= 16 && hasPortIf(p04, 'IF_03_GPIO_Opto_PowerLoss') && hasAllocRole(scen, sysF, 'F2_KendaliProteksiDaya', 'F2_1_PutusSambungSuplaiDaya', p04, 'R'));
%% TC-13
    assert(hasConn(s1.Architecture, p03.Name, p08.Name, 'IF02_UART_Out', 'IF02_UART_In') && hasPortIf(p03, 'IF_01_AC_220V'));
%% TC-14
    assert(hasConn(s1.Architecture, p05.Name, p12.Name, 'Flash_NVS_Out', 'Flash_NVS_In') && ~isempty(p05.Architecture.getComponent('P05_2_AESXTSFlash8MB')));
%% TC-15
    assert(hasConn(s2.Architecture, p15.Name, p16.Name, 'Ingest_Out', 'Broker_In') && hasPortIf(p12, 'IF_05_MQTT_TLS_8883'));
%% TC-16a
    assert(readNumericProp(p05, 'Integration_TRL') >= 5 && hasConn(s1.Architecture, p05.Name, p10.Name, 'Core1_RTOS_Out', 'Core1_Exec_In') && hasConn(s1.Architecture, p05.Name, p12.Name, 'WDT_Reset_Out', 'WDT_Reset_In'));
%% TC-16b
    assert(hasConn(s2.Architecture, p16.Name, p19.Name, 'TSDBWrite_Out', 'Ingest_In') && hasAllocRole(scen, sysF, 'F6_TerimaSimpanTelemetriTerpusat', 'F6_1_TerimaValidasiLaluLintas', p15, 'R'));
%% TC-17
    assert(~isempty(p05.Architecture.getComponent('P05_2_AESXTSFlash8MB')) && hasConn(s1.Architecture, p05.Name, p12.Name, 'Flash_NVS_Out', 'Flash_NVS_In'));
%% TC-18
    assert(hasConn(s1.Architecture, p05.Name, p11.Name, 'Core0_HMAC_Out', 'Core0_Exec_In') && hasConn(s1.Architecture, p12.Name, p11.Name, 'CmdIn_Out', 'CmdIn_In'));
%% TC-19
    assert(readNumericProp(p01, 'IsolationVAC') >= 2500 && readNumericProp(p02, 'IsolationVAC') >= 3000 && readNumericProp(p03, 'IsolationVAC') >= 5000 && readNumericProp(p04, 'IsolationVAC') >= 5000);
%% TC-20
    assert(hasPortIf(p07, 'IF_08_HMI_LCD_SoftAP') && hasPortIf(p07, 'IF_INT_DC_Power_LV'));
%% TC-21
    assert(hasConn(s1.Architecture, p07.Name, p13.Name, 'IF04_Btn5s_Out', 'IF04_Btn5s_In') && hasConn(s1.Architecture, p05.Name, p13.Name, 'IF08_Tech_Out', 'IF08_Tech_In'));
%% TC-22
    assert(abs(readNumericProp(sysP, 'UnitCostIDR') - 736053) < 1e-6 && abs(readNumericProp(s1, 'UnitCostIDR') - 349000) < 1e-6 && abs(readNumericProp(s2, 'UnitCostIDR') - 255053) < 1e-6);
%% TC-23
    assert(hasConn(s2.Architecture, p15.Name, p16.Name) && hasConn(s2.Architecture, p16.Name, p19.Name) && hasConn(s2.Architecture, p19.Name, p18.Name) && hasConn(s2.Architecture, p18.Name, p20.Name));
%% TC-24
    assert(hasConn(s1.Architecture, p05.Name, p09.Name, 'IF06_NTP_Out', 'IF06_NTP_In') && hasConn(s1.Architecture, p09.Name, p06.Name, 'IF04_RTCSync_Out', 'IF04_Sync_In'));
%% TC-25
    assert(hasConn(s1.Architecture, p09.Name, p14.Name, 'LCDKwh_Out', 'LCDKwh_In') && hasAllocRole(scen, sysF, 'F3_HitungEnergiBiayaWaktu', 'F3_2_HitungEstimasiBiayaLokal', p09, 'R'));
%% TC-26
    assert(hasConn(s2.Architecture, p18.Name, p17.Name, 'ActionEng_Out', 'Action_In') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_1_KelolaTarifKosongIndeksAwal', p17, 'R'));
%% TC-27
    assert(hasConn(s2.Architecture, p17.Name, p18.Name, 'AlertAPI_Out', 'Alert_In') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_2_KelolaTagihanTenggangKomp', p17, 'R'));
%% TC-28
    assert(hasConn(s1.Architecture, p07.Name, p14.Name, 'IF04_Btn2s_Out', 'IF04_Btn2s_In') && hasConn(s1.Architecture, p06.Name, p14.Name, 'IF04_Vbat_Out', 'IF04_Vbat_In'));
%% TC-29a
    assert(hasConn(s2.Architecture, p17.Name, p19.Name, 'BillWrite_Out', 'BillTx_In') && hasAllocRole(scen, sysF, 'F2_KendaliProteksiDaya', 'F2_1_PutusSambungSuplaiDaya', p04, 'R'));
%% TC-29b
    assert(hasConn(s2.Architecture, p19.Name, p17.Name, 'QueryData_Out', 'QueryData_In') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_1_KelolaTarifKosongIndeksAwal', p17, 'R'));
%% TC-30
    assert(hasPortIf(p15, 'IF_05_MQTT_TLS_8883') && hasConn(mp.Architecture, sysP.Name, 'EXT07_JaringanWiFiISPGedung'));
%% TC-31
    assert(hasConn(s2.Architecture, p20.Name, p18.Name, 'REST_Req_Out', 'UI_Req_In') && hasPortIf(p20, 'IF_07_HTTPS_TLS13_WSS'));
%% TC-32a
    assert(hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_4_AutentikasiPenggunaSajiAntarmuka', p18, 'R') && hasConn(s2.Architecture, p18.Name, p20.Name, 'WSS_JSON_Out', 'API_In'));
%% TC-32b
    assert(hasPortIf(p20, 'IF_07_HTTPS_TLS13_WSS') && hasConn(s2.Architecture, p18.Name, p19.Name, 'AuditLog_Out', 'AuditLog_In') && hasConn(mp.Architecture, 'EXT02_PenghuniKos', sysP.Name));
%% TC-33
    assert(hasPortIf(p08, 'IF_02_UART_Opto_9600') && hasAllocRole(scen, sysF, 'F1_UkurValidasiListrik', 'F1_2_ValidasiDataSaringBocor', p08, 'R'));
%% TC-34
    assert(readNumericProp(p01, 'CreepageMM') >= 6.0 && readNumericProp(p04, 'CreepageMM') >= 10.0);
%% TC-35
    assert(hasAllocRole(scen, sysF, 'F1_UkurValidasiListrik', 'F1_3_IsolasiLindungiJalurWadah', p01, 'R') && readNumericProp(p01, 'COTS_TRL') == 9 && readNumericProp(p01, 'Integration_TRL') == 5);
%% TC-36
    assert(readNumericProp(p01, 'MaxCurrentA') >= 16 && hasConn(s1.Architecture, p01.Name, p02.Name));
%% TC-37
    assert(hasConn(s1.Architecture, p11.Name, p12.Name, 'AckSec_Out', 'AckSec_In') && hasConn(s1.Architecture, p05.Name, p11.Name, 'Flash_NVS_Out', 'Flash_NVS_In'));
%% TC-38
    assert(hasConn(s2.Architecture, p16.Name, p15.Name, 'BrokerCmd_Out', 'BrokerCmd_In') && hasConn(s2.Architecture, p16.Name, p17.Name, 'Reconcile_Out', 'AckReconc_In'));
%% TC-39
    assert(hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_3_ValidasiKeaslianIdempFailSafe', p11, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_3_TerbitPerintahRekonsiliasi', p16, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_3_TerbitPerintahRekonsiliasi', p17, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_4_AutentikasiPenggunaSajiAntarmuka', p18, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_4_AutentikasiPenggunaSajiAntarmuka', p20, 'R') && hasConn(s1.Architecture, p09.Name, p11.Name, 'TimeValid_Out', 'TimeValid_In') && hasConn(s2.Architecture, p16.Name, p18.Name, 'AlertAPI_Out', 'AlertIngest_In'));
%% TC-40
    assert(hasPortIf(p09, 'IF_06_NTP_UDP_123') && hasConn(s1.Architecture, p09.Name, p06.Name, 'IF04_RTCSync_Out', 'IF04_Sync_In'));
%% TC-41a
    assert(hasConn(s1.Architecture, p08.Name, p10.Name, 'ValidIP_Out', 'ValidIP_In') && hasAllocRole(scen, sysF, 'F2_KendaliProteksiDaya', 'F2_3_ProteksiBebanLebihLockout', p10, 'R'));
%% TC-41b
    assert(hasConn(s1.Architecture, p10.Name, p14.Name, 'WeldLCD_Out', 'WeldLCD_In') && hasConn(s1.Architecture, p11.Name, p10.Name, 'ResetOvl_Out', 'ResetOvl_In'));
%% TC-42a
    assert(hasConn(s1.Architecture, p02.Name, p12.Name, 'IF03_PwrLoss_Out', 'IF03_PwrLoss_In') && hasConn(s1.Architecture, p05.Name, p12.Name, 'Flash_NVS_Out', 'Flash_NVS_In') && hasConn(s1.Architecture, p12.Name, p14.Name, 'NetLCD_Out', 'NetLCD_In'));
%% TC-42b
    assert(hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_2_KelolaTagihanTenggangKomp', p17, 'R') && hasConn(s2.Architecture, p17.Name, p19.Name, 'BillWrite_Out', 'BillTx_In'));
%% TC-43
    assert(hasConn(s1.Architecture, p05.Name, p13.Name, 'Flash_NVS_Out', 'Flash_NVS_In') && hasConn(s1.Architecture, p13.Name, p14.Name, 'OTALCD_Out', 'OTALCD_In'));
%% TC-44
    assert(hasConn(s1.Architecture, p13.Name, p12.Name, 'CfgSave_Out', 'CfgSave_In') && hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_1_SimpanDataStatusPersisten', p12, 'R'));
%% TC-45
    assert(hasConn(s2.Architecture, p15.Name, p16.Name, 'Ingest_Out', 'Broker_In') && hasConn(s2.Architecture, p20.Name, p18.Name, 'REST_Req_Out', 'UI_Req_In'));
%% TC-46
    assert(hasConn(s1.Architecture, p01.Name, p07.Name, 'IF08_SealProt_Out', 'IF08_SealProt_In') && hasAllocRole(scen, sysF, 'F1_UkurValidasiListrik', 'F1_3_IsolasiLindungiJalurWadah', p01, 'R'));
%% TC-47
    assert(~isempty(p05.Architecture.getComponent('P05_4_HardwareWatchdog10s')) && hasConn(s1.Architecture, p05.Name, p12.Name, 'WDT_Reset_Out', 'WDT_Reset_In'));
%% TC-48
    assert(hasConn(s1.Architecture, p13.Name, p11.Name, 'WipeReq_Out', 'WipeReq_In') && hasAllocRole(scen, sysF, 'F8_KomisioningDiagnostikSiklusHidup', 'F8_4_HapusBersihKredensialWipe', p11, 'R'));
%% TC-49
    assert(readNumericProp(p01, 'MaxCurrentA') >= 16 && hasConn(s1.Architecture, p12.Name, p11.Name, 'CmdIn_Out', 'CmdIn_In') && hasConn(s1.Architecture, p09.Name, p12.Name, 'KwhCost_Out', 'KwhCost_In') && hasConn(s2.Architecture, p17.Name, p19.Name, 'BillWrite_Out', 'BillTx_In') && hasConn(s2.Architecture, p20.Name, p18.Name, 'REST_Req_Out', 'UI_Req_In') && hasAllocRole(scen, sysF, 'F1_UkurValidasiListrik', 'F1_3_IsolasiLindungiJalurWadah', p01, 'R') && hasAllocRole(scen, sysF, 'F3_HitungEnergiBiayaWaktu', 'F3_1_AkumulasiEnergiTutupSiklus', p09, 'R') && hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_1_SimpanDataStatusPersisten', p12, 'R') && hasAllocRole(scen, sysF, 'F4_PersistensiKeamananLuring', 'F4_3_ValidasiKeaslianIdempFailSafe', p11, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_1_KelolaTarifKosongIndeksAwal', p17, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_3_TerbitPerintahRekonsiliasi', p16, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_4_AutentikasiPenggunaSajiAntarmuka', p18, 'R') && hasAllocRole(scen, sysF, 'F7_KelolaTagihanOtoritasWeb', 'F7_4_AutentikasiPenggunaSajiAntarmuka', p20, 'R'));
end

function tf = hasImplementLink(comp, targetSrId)
    lo = slreq.outLinks(comp);
    tf = false;
    for j = 1:numel(lo)
        if strcmp(lo(j).Type, 'Implement') && ~isempty(lo(j).destination) ...
                && strcmp(char(lo(j).destination.id), targetSrId)
            tf = true;
            return;
        end
    end
end

function ids = parseSrIdTokens(rawStr)
    toks = regexp(char(rawStr), '(?:SR-)?(\d+[ab]?)', 'tokens');
    ids = strings(1, numel(toks));
    for ii = 1:numel(toks)
        ids(ii) = "SR-" + string(toks{ii}{1});
    end
    ids = reshape(unique(ids), 1, []);
end

function closeHeadlessSession()
    try, slreq.clear(); catch, end
    try, systemcomposer.allocation.AllocationSet.closeAll(); catch, end
    try, bdclose('all'); catch, end
    try, Simulink.data.dictionary.closeAll('-discard'); catch, end
    try, systemcomposer.profile.Profile.closeAll(); catch, end
end
