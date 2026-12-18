function build_spm_model()
% BUILD_SPM_MODEL Pembangun programatik model MBSE MATLAB System Composer Kelompok 06.
% Proyek : Smart Power Monitoring & Management System (Single-Tenant Maks 50 Kamar)
% Output : SPM_Profile.xml, SPM_Interfaces.sldd, SPM_Functional.slx,
%          SPM_Physical.slx, SPM_Allocation.mldatx, SPM_Requirements.slreqx,
%          berkas .slmx pendamping, serta ekspor PNG 300 dpi di exports/.

    modelDir = fileparts(mfilename('fullpath'));
    if isempty(modelDir), modelDir = pwd; end
    oldDir = pwd;
    cleanupDir = onCleanup(@() cd(oldDir)); %#ok<NASGU>
    cd(modelDir);
    addpath(modelDir);

    fprintf('================================================================\n');
    fprintf('  BUILD MODEL MBSE MATLAB SYSTEM COMPOSER - KELOMPOK 06\n');
    fprintf('================================================================\n');

    cleanupWorkspace(modelDir);

    fprintf('[1/6] Membangun SPM_Profile.xml...\n');
    buildProfile();

    fprintf('[2/6] Membangun SPM_Interfaces.sldd (ICD IF-01..IF-08 & 4 Media)...\n');
    buildDictionary();

    fprintf('[3/6] Membangun SPM_Functional.slx (8 F / 25 Sub-Fungsi & View 1)...\n');
    [mf, funcMap] = buildFunctionalModel();

    fprintf('[4/6] Membangun SPM_Physical.slx (SYS->S1/S2->P01..P20 & Views 2-5)...\n');
    [mp, physMap] = buildPhysicalModel();

    fprintf('[5/6] Membangun SPM_Allocation.mldatx (ALC-01: 28 R + 61 S = 89)...\n');
    buildAllocations(funcMap, physMap);

    fprintf('[6/6] Membangun SPM_Requirements.slreqx & Link Sets (.slmx)...\n');
    buildRequirements(modelDir, funcMap, physMap);

    fprintf('[+] Mengekspor diagram resolusi tinggi (PNG 300 dpi) ke exports/...\n');
    exportAllDiagrams(modelDir, mf, mp);

    if ~usejava('desktop')
        closeModelSessions();
    end

    fprintf('================================================================\n');
    fprintf('  BUILD SELESAI! Jalankan verify_spm_model untuk audit menyeluruh.\n');
    fprintf('================================================================\n');
end

%% ========================================================================
%% 0. PEMBERSIHAN IDEMPOTEN
%% ========================================================================
function cleanupWorkspace(modelDir)
    closeModelSessions();

    patterns = {'SPM_*.slx','SPM_*.sldd','SPM_*.xml','SPM_*.mldatx', ...
                'SPM_*.slreqx','*.slmx','*.slxc','*.slx.autosave'};
    for k = 1:numel(patterns)
        files = dir(fullfile(modelDir, patterns{k}));
        for j = 1:numel(files)
            delete(fullfile(modelDir, files(j).name));
        end
    end
    expDir = fullfile(modelDir, 'exports');
    if ~exist(expDir, 'dir')
        mkdir(expDir);
    end
end

%% ========================================================================
%% 1. PROFILE & STEREOTYPES (SPM_Profile.xml)
%% ========================================================================
function buildProfile()
    prof = systemcomposer.profile.Profile.createProfile('SPM_Profile');

    % Base stereotype seluruh elemen fisik, subkomponen, & entitas eksternal
    stBase = prof.addStereotype('SPMElement', 'AppliesTo', 'Component', 'Abstract', true, ...
        'Description', 'Atribut rekayasa komponen Smart Power Monitoring & Management System');
    stBase.addProperty('ElementID',           'Type', 'string',              'DefaultValue', '');
    stBase.addProperty('ComponentCategory',   'Type', 'SPM_CategoryEnum',    'DefaultValue', 'SPM_CategoryEnum.Hardware');
    stBase.addProperty('SubsystemID',         'Type', 'SPM_SubsystemEnum',   'DefaultValue', 'SPM_SubsystemEnum.S1_Edge');
    stBase.addProperty('IsPrimaryComponent',  'Type', 'boolean',             'DefaultValue', 'false');
    stBase.addProperty('COTS_TRL',            'Type', 'int32',               'DefaultValue', '9', 'Min', int64(1), 'Max', int64(9));
    stBase.addProperty('Integration_TRL',     'Type', 'int32',               'DefaultValue', '5', 'Min', int64(1), 'Max', int64(9));
    stBase.addProperty('UnitCostIDR',         'Type', 'double',              'DefaultValue', '0', 'Units', 'IDR');
    stBase.addProperty('IsSPOF',              'Type', 'boolean',             'DefaultValue', 'false');
    stBase.addProperty('MaxCurrentA',         'Type', 'double',              'DefaultValue', '0', 'Units', 'A');
    stBase.addProperty('CreepageMM',          'Type', 'double',              'DefaultValue', '0', 'Units', 'mm');
    stBase.addProperty('IsolationVAC',        'Type', 'double',              'DefaultValue', '0', 'Units', 'VAC');
    stBase.addProperty('VoltageZone',         'Type', 'SPM_VoltageZoneEnum', 'DefaultValue', 'SPM_VoltageZoneEnum.LV_3V3_5V');
    stBase.addProperty('InCriticalCutoffPath','Type', 'boolean',             'DefaultValue', 'false');
    stBase.addProperty('InHVIsolationView',   'Type', 'boolean',             'DefaultValue', 'false');

    prof.addStereotype('HardwareComponent', 'Parent', stBase);
    prof.addStereotype('Sensor',            'Parent', stBase);
    prof.addStereotype('Actuator',          'Parent', stBase);
    prof.addStereotype('EmbeddedSoftware',  'Parent', stBase);
    prof.addStereotype('CloudService',      'Parent', stBase);
    prof.addStereotype('ExternalEntity',    'Parent', stBase);

    % Stereotype elemen fungsional (SPM_Functional.slx)
    stFunc = prof.addStereotype('FunctionalBlock', 'AppliesTo', 'Component');
    stFunc.addProperty('FunctionID',     'Type', 'string',           'DefaultValue', '');
    stFunc.addProperty('Swimlane',       'Type', 'SPM_SwimlaneEnum', 'DefaultValue', 'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi');
    stFunc.addProperty('MediaTypes',     'Type', 'string',           'DefaultValue', '''Data''');
    stFunc.addProperty('RequirementIDs', 'Type', 'string',           'DefaultValue', '');
    stFunc.addProperty('IsLeafFunction', 'Type', 'boolean',          'DefaultValue', 'false');

    % Stereotype metadata ICD 8 butir (SPM_Interfaces.sldd)
    stIf = prof.addStereotype('SPMInterfaceMeta', 'AppliesTo', 'Interface');
    stIf.addProperty('InterfaceID', 'Type', 'string', 'DefaultValue', '');
    stIf.addProperty('ElementType', 'Type', 'string', 'DefaultValue', '''Connector''');
    stIf.addProperty('Protocol',    'Type', 'string', 'DefaultValue', '');
    stIf.addProperty('StewardTim',  'Type', 'string', 'DefaultValue', '');
    stIf.addProperty('TimingSpec',  'Type', 'string', 'DefaultValue', '');

    % Stereotype Allocation Set (ALC-01)
    stAlc = prof.addStereotype('FunctionalAllocation', 'AppliesTo', 'Allocation');
    stAlc.addProperty('Role',               'Type', 'string', 'DefaultValue', '''R''');
    stAlc.addProperty('ExecutionFrequency', 'Type', 'string', 'DefaultValue', '''On-demand''');
    stAlc.addProperty('RequirementIDs',     'Type', 'string', 'DefaultValue', '');

    % Custom Link Stereotype untuk Requirements Toolbox (tanpa Parent)
    prof.addStereotype('Allocates', 'AppliesTo', 'Link', ...
        'Description', 'Menautkan alokasi kebutuhan sistem (SR) ke sub-fungsi (F#.#)');

    prof.save();
end

%% ========================================================================
%% 2. INTERFACE DICTIONARY (SPM_Interfaces.sldd)
%% ========================================================================
function buildDictionary()
    dict = systemcomposer.createDictionary('SPM_Interfaces.sldd');
    dict.applyProfile('SPM_Profile');

    % ValueTypes baku (6 tipe berbatas satuan)
    vtVolt  = dict.addValueType('VoltageRMS_V', 'DataType', 'double', 'Units', 'V',   'Minimum', '0', 'Maximum', '300');
    vtCurr  = dict.addValueType('CurrentRMS_A', 'DataType', 'double', 'Units', 'A',   'Minimum', '0', 'Maximum', '20');
    vtPower = dict.addValueType('PowerActive_W','DataType', 'double', 'Units', 'W',   'Minimum', '0', 'Maximum', '4000');
    vtFreq  = dict.addValueType('Frequency_Hz', 'DataType', 'double', 'Units', 'Hz',  'Minimum', '45','Maximum', '65');
    vtKwh   = dict.addValueType('Energy_kWh',   'DataType', 'double', 'Units', 'kWh', 'Minimum', '0');
    vtCost  = dict.addValueType('Cost_IDR',     'DataType', 'double', 'Units', 'IDR', 'Minimum', '0');

    % IF-01: PhysicalInterface Daya AC 220 VAC (EF-01, EF-02)
    if01 = dict.addPhysicalInterface('IF_01_AC_220V');
    if01.setDescription('Daya AC 1 Fasa 176-264 VAC 50 Hz, maks 10 A kontinu (puncak 16 A), creepage >= 6.0 mm');
    if01.addElement('AC_220V_Mains_1Phase', 'Type', 'electrical.electrical');
    tagIfMeta(if01, 'IF-01', 'Isolator & Connector', 'PUIL / SNI 220 VAC 50 Hz', 'Tim HW/PCB', 'Kontinu 24/7; putus <= 2.0 s');

    % IF-02: UART 9600 bps Optokopler PC817 (BL0942 -> ESP32-S3)
    if02 = dict.addInterface('IF_02_UART_Opto_9600');
    if02.setDescription('Frame 23-byte BL0942 via UART 9600 bps 8-N-1 terisolasi 2x PC817 5000 Vrms + 8-bit inverted checksum ~(Sum & 0xFF); V_rms/I_rms/P_active/freq_hz dikirim IC, cos_phi dihitung firmware P08/P09');
    addTypedEl(if02, 'V_rms',          vtVolt);
    addTypedEl(if02, 'I_rms',          vtCurr);
    addTypedEl(if02, 'P_active',       vtPower);
    addTypedEl(if02, 'freq_hz',        vtFreq);
    addPrimEl(if02,  'checksum_valid', 'boolean', '',  '',  '');
    tagIfMeta(if02, 'IF-02', 'Isolator & Converter', 'UART 9600 bps 8-N-1 Opto PC817', 'Tim HW/PCB <-> Firmware', 'Akuisisi <= 5.0 s');

    % IF-03: GPIO Optokopler Relai & Power-Loss Interrupt
    if03 = dict.addInterface('IF_03_GPIO_Opto_PowerLoss');
    if03.setDescription('Sinyal RELAY_DRIVE 3.3V -> PC817 (5 kVrms) -> transistor NPN driver S8050/2N2222 + resistor -> koil 5V HF115F (~80 mA, 5 kVAC) & PWR_LOSS_IRQ komparator');
    addPrimEl(if03, 'RELAY_DRIVE',  'boolean', '', '', '');
    addPrimEl(if03, 'PWR_LOSS_IRQ', 'boolean', '', '', '');
    tagIfMeta(if03, 'IF-03', 'Isolator & Converter', 'GPIO 3.3V Opto PC817 + NPN Driver + ISR Falling Edge', 'Tim HW/PCB <-> Firmware', 'Aktuasi <= 2.0 s; ISR 0 kWh hilang');

    % IF-04: I2C 100 kHz RTC/LCD (via Level Shifter 3.3V<->5V), Switched Divider ADC & GPIO Tombol 5s/2s
    if04 = dict.addInterface('IF_04_I2C_RTC_LCD_GPIO');
    if04.setDescription('Bus I2C 100 kHz (DS3231 0x68 3.3V + OSF 0x0F[7], PCF8574 LCD 0x27 5V via level shifter BSS138/PCA9306), switched divider ADC V_bat CR2032, dan tombol taktil 5s/2s');
    addPrimEl(if04, 'rtc_wib_epoch', 'double',  's', '', '');
    addPrimEl(if04, 'rtc_vbat_volt', 'double',  'V', '0', '5');
    addPrimEl(if04, 'lcd_text_32ch', 'string',  '',  '',  '');
    addPrimEl(if04, 'btn_mode_pulse','uint8',   '',  '0', '2');
    tagIfMeta(if04, 'IF-04', 'Connector & Converter', 'I2C 100 kHz + Level Shifter + Switched ADC + GPIO', 'Tim Firmware', 'Auto-paging 5 +/- 0.5 s; Diagnostik <= 5 s');

    % IF-05: MQTT over TLS Port 8883 (DF-09, ADR-0006)
    if05 = dict.addInterface('IF_05_MQTT_TLS_8883');
    if05.setDescription('MQTT TLS Port 8883 QoS 1 LWT, HMAC-SHA256 NVS unik unit, Command UUID, carry_over_kwh + billing_cycle_id (hot-swap) & Batch FIFO 72h');
    addPrimEl(if05,  'device_id',        'string', '', '', '');
    addPrimEl(if05,  'command_uuid',     'string', '', '', '');
    addPrimEl(if05,  'nonce',            'string', '', '', '');
    addPrimEl(if05,  'ts_epoch',         'double', 's', '', '');
    addPrimEl(if05,  'hmac_sha256',      'string', '', '', '');
    addTypedEl(if05, 'energy_kwh',       vtKwh);
    addTypedEl(if05, 'carry_over_kwh',   vtKwh);
    addPrimEl(if05,  'billing_cycle_id', 'string', '', '', '');
    addTypedEl(if05, 'est_cost_idr',     vtCost);
    tagIfMeta(if05, 'IF-05', 'Converter & Isolator', 'Wi-Fi 2.4 GHz + MQTT TLS 8883 QoS 1', 'Tim Firmware <-> Cloud', 'Telemetri 60 +/- 2 s; Jitter <= 10 m; ACK <= 10 s');

    % IF-06: NTP UDP Port 123 & Fallback TLS (DF-08)
    if06 = dict.addInterface('IF_06_NTP_UDP_123');
    if06.setDescription('NTP RFC 5905 UDP Port 123 dengan fallback MQTT 8883 / TLS 1.3 Date');
    addPrimEl(if06, 'utc_epoch',  'double',  's', '', '');
    addPrimEl(if06, 'time_valid', 'boolean', '',  '', '');
    tagIfMeta(if06, 'IF-06', 'Connector & Converter', 'NTP UDP 123 + Fallback TLS', 'Tim Firmware', 'Sinkronisasi per 24 jam; timeout >= 15 s x 3');

    % IF-07: Web RBAC HTTPS TLS 1.3 / WSS (DF-01, 02, 04, 05)
    if07 = dict.addInterface('IF_07_HTTPS_TLS13_WSS');
    if07.setDescription('HTTPS TLS 1.3 REST API & WSS RBAC (JWT Pemilik <= 12j, Penghuni <= 7h, HTTP 403)');
    addPrimEl(if07, 'jwt_token',        'string', '', '', '');
    addPrimEl(if07, 'billing_action',   'string', '', '', '');
    addPrimEl(if07, 'dashboard_view',   'string', '', '', '');
    addPrimEl(if07, 'http_status_code', 'int32',  '', '100', '599');
    tagIfMeta(if07, 'IF-07', 'Isolator & Connector', 'HTTPS TLS 1.3 & WSS JSON', 'Tim Cloud/Web', 'Latensi UI <= 3.0 s (50 kamar); Alert <= 3 s');

    % IF-08: HMI Lokal LCD & SoftAP WPA2/WPA3 (DF-03, 06, 07)
    if08 = dict.addInterface('IF_08_HMI_LCD_SoftAP');
    if08.setDescription('LCD 1602 (5.55 mm >= 1.5 m), tombol tersegel 5s/2s, SoftAP WPA2/WPA3 unik & OTA bertanda tangan');
    addPrimEl(if08, 'lcd_visual_line', 'string', '', '', '');
    addPrimEl(if08, 'softap_cfg_form', 'string', '', '', '');
    addPrimEl(if08, 'diag_err_code',   'string', '', '', '');
    addPrimEl(if08, 'signed_ota_meta', 'string', '', '', '');
    tagIfMeta(if08, 'IF-08', 'Isolator & Converter', 'Optik HD44780 + Wi-Fi SoftAP WPA2/WPA3', 'Tim Firmware <-> HW', 'Komisioning <= 10 m; Diagnostik <= 5 s');

    % Antarmuka Internal Fisik (tidak menambah ICD eksternal baru)
    ifDc = dict.addPhysicalInterface('IF_INT_DC_Power_LV');
    ifDc.setDescription('Suplai DC terisolasi galvanis 5 VDC, load switch SY6280/MT9700 (400-450 mA) + dioda Schottky + LDO 3.3 VDC ke penyangga MCU 3300-4700 uF low-ESR + ISR PWR_LOSS_IRQ (NVS pre-erased ~2-5 ms); catu floating HV 3.3 V internal P03 untuk BL0942 dan P02->P03 khusus sisi LV PC817');
    ifDc.addElement('DC_3V3_5V_Regulated', 'Type', 'electrical.electrical');
    tagIfMeta(ifDc, 'IF-INT-DC', 'Isolator & Connector', 'SMPS 3 kVAC + Load Switch SY6280 + LDO 3.3V + Schottky + 3300-4700 uF', 'Tim HW/PCB', 'Stabil kontinu + target Hold-Up >= 50 ms pasca load-shedding');

    ifRtos = dict.addInterface('IF_INT_Edge_RTOS_Data');
    ifRtos.setDescription('Antrian FreeRTOS internal ESP32-S3 antar-task Core 0 dan Core 1 (P08..P14); cos_phi dihitung P08/P09, NVS wear-leveled >= 64 KB (eFuse KEK + kunci operasional NVS), ring-buffer 64-128 UUID');
    addTypedEl(ifRtos, 'V_rms',            vtVolt);
    addTypedEl(ifRtos, 'I_rms',            vtCurr);
    addTypedEl(ifRtos, 'P_active',         vtPower);
    addTypedEl(ifRtos, 'freq_hz',          vtFreq);
    addPrimEl(ifRtos,  'cos_phi',          'double', '1', '0', '1');
    addTypedEl(ifRtos, 'energy_kwh',       vtKwh);
    addTypedEl(ifRtos, 'carry_over_kwh',   vtKwh);
    addPrimEl(ifRtos,  'billing_cycle_id', 'string', '', '', '');
    addTypedEl(ifRtos, 'est_cost_idr',     vtCost);
    addPrimEl(ifRtos,  'state_or_alarm',   'string', '', '', '');
    tagIfMeta(ifRtos, 'IF-INT-RTOS', 'Connector', 'FreeRTOS Queues & NVS AES-XTS (>= 64 KB)', 'Tim Firmware', 'Akuisisi <= 5 s; NVS 15 m/ISR; WDT 10 s (pulih <= 5 s)');

    ifCloud = dict.addInterface('IF_INT_Cloud_Docker_RPC');
    ifCloud.setDescription('Pertukaran data internal Docker Compose S2 (P15..P20)');
    addPrimEl(ifCloud, 'service_msg', 'string', '', '', '');
    addPrimEl(ifCloud, 'sql_status',  'int32',  '', '0', '999');
    tagIfMeta(ifCloud, 'IF-INT-CLOUD', 'Connector', 'Docker Bridge TCP/SQL/REST', 'Tim Cloud/Web', 'Latensi internal < 5 ms');

    % 4 Media Aliran Kossiakoff untuk SPM_Functional.slx
    mEnergy = dict.addPhysicalInterface('IF_Media_Energy');
    mEnergy.addElement('EnergyFlow_220VAC_DC', 'Type', 'electrical.electrical');

    mSignal = dict.addInterface('IF_Media_Signal');
    addPrimEl(mSignal, 'signal_pulse', 'boolean', '', '', '');

    mData = dict.addInterface('IF_Media_Data');
    addPrimEl(mData, 'data_record', 'string', '', '', '');

    mMat = dict.addInterface('IF_Media_Material');
    addPrimEl(mMat, 'physical_barrier_ok', 'boolean', '', '', '');

    dict.save();
end

function addTypedEl(iface, name, valTypeObj)
    el = iface.addElement(name);
    el.setType(valTypeObj);
end

function addPrimEl(iface, name, typeStr, unitsStr, minStr, maxStr)
    el = iface.addElement(name);
    el.setTypeFromString(typeStr);
    if ~isempty(unitsStr), el.setUnits(unitsStr); end
    if ~isempty(minStr),   el.setMinimum(minStr); end
    if ~isempty(maxStr),   el.setMaximum(maxStr); end
end

function tagIfMeta(iface, ifId, elType, proto, steward, timing)
    iface.applyStereotype('SPM_Profile.SPMInterfaceMeta');
    iface.setProperty('SPM_Profile.SPMInterfaceMeta.InterfaceID', ifId);
    iface.setProperty('SPM_Profile.SPMInterfaceMeta.ElementType', elType);
    iface.setProperty('SPM_Profile.SPMInterfaceMeta.Protocol',    proto);
    iface.setProperty('SPM_Profile.SPMInterfaceMeta.StewardTim',  steward);
    iface.setProperty('SPM_Profile.SPMInterfaceMeta.TimingSpec',  timing);
end

%% ========================================================================
%% 3. MODEL ARSITEKTUR FUNGSIONAL (SPM_Functional.slx)
%% ========================================================================
function [mf, funcMap] = buildFunctionalModel()
    mf = systemcomposer.createModel('SPM_Functional');
    mf.linkDictionary('SPM_Interfaces.sldd');
    mf.applyProfile('SPM_Profile');
    rootArch = mf.Architecture;

    funcMap = containers.Map();

    % Entitas Eksternal CTX-01 di root
    extSpecs = getExternalEntitySpecs();
    for k = 1:numel(extSpecs)
        s = extSpecs(k);
        c = rootArch.addComponent(s.BlockName);
        applyExtProps(c, s);
        funcMap(s.ID) = c;
    end

    % Wrapper batas sistem fungsional
    sysF = rootArch.addComponent('SYS_FunctionalArchitecture');
    sysF.applyStereotype('SPM_Profile.FunctionalBlock');
    sysF.setProperty('SPM_Profile.FunctionalBlock.FunctionID',     'SYS-FUNC');
    sysF.setProperty('SPM_Profile.FunctionalBlock.Swimlane',       'SPM_SwimlaneEnum.SL_All');
    sysF.setProperty('SPM_Profile.FunctionalBlock.MediaTypes',     'Energy, Signal, Data, Material');
    sysF.setProperty('SPM_Profile.FunctionalBlock.RequirementIDs', 'SR-22');
    sysF.setProperty('SPM_Profile.FunctionalBlock.IsLeafFunction', 'false');
    funcMap('SYS-FUNC') = sysF;

    % 8 Fungsi Utama & 25 Sub-Fungsi (murni agnostik teknologi)
    mainDefs = { ...
        'F1', 'F1_UkurValidasiListrik',           'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Energy, Signal, Data, Material', 'SR-01,13,19,33,34,35,36,46,49'; ...
        'F2', 'F2_KendaliProteksiDaya',           'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Energy, Signal, Data',           'SR-08,09,12,29a,41a,41b'; ...
        'F3', 'F3_HitungEnergiBiayaWaktu',        'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Energy, Signal',           'SR-02,03,24,25,40,49'; ...
        'F4', 'F4_PersistensiKeamananLuring',     'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',                   'SR-06,09,11,14,15,16a,17,18,30,37,39,42a,44,45,47,49'; ...
        'F5', 'F5_SajikanInfoPeringatanLokal',    'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',                   'SR-04,05,10,20,27,41b,42a'; ...
        'F6', 'F6_TerimaSimpanTelemetriTerpusat', 'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                         'SR-06,16b,23,30,45'; ...
        'F7', 'F7_KelolaTagihanOtoritasWeb',      'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                         'SR-07,08,18,23,26,27,29a,29b,31,32a,32b,37,38,39,41b,42b,45,49'; ...
        'F8', 'F8_KomisioningDiagnostikSiklusHidup','SPM_SwimlaneEnum.SL_4_KomisioningDiagnostik',  'Signal, Data, Material',       'SR-21,28,40,43,44,45,46,48' ...
    };
    for k = 1:size(mainDefs, 1)
        fId = mainDefs{k,1};
        fc  = sysF.Architecture.addComponent(mainDefs{k,2});
        fc.applyStereotype('SPM_Profile.FunctionalBlock');
        fc.setProperty('SPM_Profile.FunctionalBlock.FunctionID',     fId);
        fc.setProperty('SPM_Profile.FunctionalBlock.Swimlane',       mainDefs{k,3});
        fc.setProperty('SPM_Profile.FunctionalBlock.MediaTypes',     mainDefs{k,4});
        fc.setProperty('SPM_Profile.FunctionalBlock.RequirementIDs', mainDefs{k,5});
        fc.setProperty('SPM_Profile.FunctionalBlock.IsLeafFunction', 'false');
        funcMap(fId) = fc;
    end

    subDefs = { ...
        'F1.1', 'F1', 'F1_1_UkurBesaranListrik',            'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Energy, Signal, Data', 'SR-01, SR-13'; ...
        'F1.2', 'F1', 'F1_2_ValidasiDataSaringBocor',       'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Data, Signal',         'SR-01, SR-33'; ...
        'F1.3', 'F1', 'F1_3_IsolasiLindungiJalurWadah',     'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Energy, Material',     'SR-19, SR-34, SR-35, SR-36, SR-46, SR-49'; ...
        'F2.1', 'F2', 'F2_1_PutusSambungSuplaiDaya',        'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Energy, Signal',       'SR-08, SR-09, SR-12, SR-29a'; ...
        'F2.2', 'F2', 'F2_2_VerifikasiPutusTertutup',       'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Signal, Data',         'SR-08'; ...
        'F2.3', 'F2', 'F2_3_ProteksiBebanLebihLockout',     'SPM_SwimlaneEnum.SL_1_AkuisisiProteksi',        'Signal, Data',         'SR-41a, SR-41b'; ...
        'F3.1', 'F3', 'F3_1_AkumulasiEnergiTutupSiklus',    'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data',                 'SR-02, SR-03, SR-49'; ...
        'F3.2', 'F3', 'F3_2_HitungEstimasiBiayaLokal',      'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data',                 'SR-25'; ...
        'F3.3', 'F3', 'F3_3_PeliharaSinkronWaktuWIB',       'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Energy, Signal', 'SR-24, SR-40'; ...
        'F4.1', 'F4', 'F4_1_SimpanDataStatusPersisten',     'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',         'SR-09, SR-11, SR-16a, SR-17, SR-42a, SR-44, SR-49'; ...
        'F4.2', 'F4', 'F4_2_TukarDataSanggaLuring72Jam',    'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',         'SR-06, SR-14, SR-15, SR-30, SR-45'; ...
        'F4.3', 'F4', 'F4_3_ValidasiKeaslianIdempFailSafe', 'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',         'SR-18, SR-37, SR-39, SR-45, SR-49'; ...
        'F4.4', 'F4', 'F4_4_PulihkanKendaliLokalMandiri',   'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Signal, Data',         'SR-16a, SR-47'; ...
        'F5.1', 'F5', 'F5_1_TampilParameterAutoPaging',     'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',         'SR-04, SR-05, SR-20'; ...
        'F5.2', 'F5', 'F5_2_TampilStatusTenggangAlarm',     'SPM_SwimlaneEnum.SL_2_PengolahanPenyajianLokal','Data, Signal',         'SR-10, SR-27, SR-41b, SR-42a'; ...
        'F6.1', 'F6', 'F6_1_TerimaValidasiLaluLintas',      'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                'SR-06, SR-16b, SR-23, SR-30, SR-45'; ...
        'F6.2', 'F6', 'F6_2_SimpanHistoriRekapTerpusat',    'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                'SR-16b, SR-23'; ...
        'F7.1', 'F7', 'F7_1_KelolaTarifKosongIndeksAwal',   'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                'SR-26, SR-29a, SR-29b, SR-49'; ...
        'F7.2', 'F7', 'F7_2_KelolaTagihanTenggangKomp',     'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                'SR-07, SR-27, SR-42b'; ...
        'F7.3', 'F7', 'F7_3_TerbitPerintahRekonsiliasi',    'SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',                'SR-07, SR-08, SR-18, SR-37, SR-38, SR-39, SR-41b, SR-49'; ...
        'F7.4', 'F7', 'F7_4_AutentikasiPenggunaSajiAntarmuka','SPM_SwimlaneEnum.SL_3_TataKelolaLayananTerpusat','Data',               'SR-23, SR-31, SR-32a, SR-32b, SR-39, SR-45, SR-49'; ...
        'F8.1', 'F8', 'F8_1_JalankanKomisioningLokal',      'SPM_SwimlaneEnum.SL_4_KomisioningDiagnostik',   'Signal, Data, Material','SR-21, SR-44, SR-45, SR-46'; ...
        'F8.2', 'F8', 'F8_2_DiagnosisKesalahanVisual',      'SPM_SwimlaneEnum.SL_4_KomisioningDiagnostik',   'Signal, Data',         'SR-28, SR-40'; ...
        'F8.3', 'F8', 'F8_3_VerifikasiPembaruanPemulihan',  'SPM_SwimlaneEnum.SL_4_KomisioningDiagnostik',   'Data',                 'SR-43'; ...
        'F8.4', 'F8', 'F8_4_HapusBersihKredensialWipe',     'SPM_SwimlaneEnum.SL_4_KomisioningDiagnostik',   'Data',                 'SR-48' ...
    };
    for k = 1:size(subDefs, 1)
        sfId = subDefs{k,1};
        pId  = subDefs{k,2};
        parentF = funcMap(pId);
        sc = parentF.Architecture.addComponent(subDefs{k,3});
        sc.applyStereotype('SPM_Profile.FunctionalBlock');
        sc.setProperty('SPM_Profile.FunctionalBlock.FunctionID',     sfId);
        sc.setProperty('SPM_Profile.FunctionalBlock.Swimlane',       subDefs{k,4});
        sc.setProperty('SPM_Profile.FunctionalBlock.MediaTypes',     subDefs{k,5});
        sc.setProperty('SPM_Profile.FunctionalBlock.RequirementIDs', subDefs{k,6});
        sc.setProperty('SPM_Profile.FunctionalBlock.IsLeafFunction', 'true');
        funcMap(sfId) = sc;
    end

    % Sambungan Root: EXT01..07 <-> SYS_FunctionalArchitecture (CTX-01)
    dLive = mf.InterfaceDictionary;
    mEn   = dLive.getInterface('IF_Media_Energy');
    mSg   = dLive.getInterface('IF_Media_Signal');
    mDt   = dLive.getInterface('IF_Media_Data');
    mMat  = dLive.getInterface('IF_Media_Material');

    connectComponents(funcMap('EXT-04'), 'EF01_AC220V_Out', 'physical', sysF, 'EF01_AC220V_In', 'physical', mEn);
    connectComponents(sysF, 'EF02_LoadAC_Out', 'physical', funcMap('EXT-05'), 'EF02_LoadAC_In', 'physical', mEn);
    connectComponents(funcMap('EXT-01'), 'DF01_Cmd_Out', 'out', sysF, 'DF01_PemilikCmd_In', 'in', mDt);
    connectComponents(sysF, 'DF02_PemilikReport_Out', 'out', funcMap('EXT-01'), 'DF02_Report_In', 'in', mDt);
    connectComponents(sysF, 'DF03_LCDVisual_Out', 'out', funcMap('EXT-02'), 'DF03_LCD_In', 'in', mSg);
    connectComponents(funcMap('EXT-02'), 'DF05_WebAuth_Out', 'out', sysF, 'DF05_PenghuniAuth_In', 'in', mDt);
    connectComponents(sysF, 'DF04_PenghuniWeb_Out', 'out', funcMap('EXT-02'), 'DF04_Web_In', 'in', mDt);
    connectComponents(funcMap('EXT-03'), 'DF06_TechLocal_Out', 'out', sysF, 'DF06_TechLocal_In', 'in', mDt);
    connectComponents(sysF, 'DF07_Diag_Out', 'out', funcMap('EXT-03'), 'DF07_Diag_In', 'in', mSg);
    connectComponents(funcMap('EXT-06'), 'DF08_NTP_Out', 'out', funcMap('EXT-07'), 'DF08_NTP_In', 'in', mDt);
    connectComponents(funcMap('EXT-07'), 'DF08_NetToSys_Out', 'out', sysF, 'DF08_NTP_In', 'in', mDt);
    % Jalur tunggal simetris dua arah DF-09 melewati EXT-07 (patuh PBD-01 / Parsimony)
    connectComponents(sysF, 'DF09_EdgeToNet_Out', 'out', funcMap('EXT-07'), 'DF09_EdgeTx_In', 'in', mDt);
    connectComponents(funcMap('EXT-07'), 'DF09_NetToCloud_Out', 'out', sysF, 'DF09_NetToCloud_In', 'in', mDt);
    connectComponents(sysF, 'DF09_CloudToNet_Out', 'out', funcMap('EXT-07'), 'DF09_CloudTx_In', 'in', mDt);
    connectComponents(funcMap('EXT-07'), 'DF09_NetToEdge_Out', 'out', sysF, 'DF09_NetToEdge_In', 'in', mDt);

    % Delegasi SYS_FunctionalArchitecture <-> F1..F8 & aliran FBD-01
    f1 = funcMap('F1'); f2 = funcMap('F2'); f3 = funcMap('F3'); f4 = funcMap('F4');
    f5 = funcMap('F5'); f6 = funcMap('F6'); f7 = funcMap('F7'); f8 = funcMap('F8');

    delegateIn(sysF, 'EF01_AC220V_In', 'physical', f1, 'AC_In', 'physical', mEn);
    connectComponents(f1, 'AC_Protected_Out', 'physical', f2, 'AC_In', 'physical', mEn);
    delegateOut(f2, 'AC_Controlled_Out', 'physical', sysF, 'EF02_LoadAC_Out', 'physical', mEn);

    connectComponents(f1, 'Sample_F3_Out', 'out', f3, 'Sample_In', 'in', mDt);
    connectComponents(f1, 'Curr_F2_Out',   'out', f2, 'ActualCurr_In', 'in', mDt);
    connectComponents(f1, 'PwrLoss_F4_Out','out', f4, 'PwrLoss_In', 'in', mSg);
    connectComponents(f1, 'RealTime_F5_Out','out',f5, 'Metrics_In', 'in', mDt);
    connectComponents(f1, 'SensorFault_Out','out',f8, 'SensorFault_In', 'in', mSg);
    connectComponents(f1, 'SealProt_Out',   'out',f8, 'SealProt_In',    'in', mMat);

    connectComponents(f2, 'SwitchStat_Out','out', f4, 'SwitchStat_In', 'in', mDt);
    connectComponents(f4, 'RelayCmd_Out',  'out', f2, 'RelayCmd_In', 'in', mSg);
    connectComponents(f2, 'TripLCD_Out',   'out', f5, 'TripFault_In', 'in', mDt);
    connectComponents(f2, 'WeldFault_Out', 'out', f8, 'RelayFault_In', 'in', mSg);

    delegateIn(sysF, 'DF08_NTP_In', 'in', f3, 'NTP_In', 'in', mDt);
    connectComponents(f3, 'EnergyTime_Out','out', f4, 'EnergyTime_In', 'in', mDt);
    connectComponents(f4, 'TimeFallback_Out','out',f3,'TimeFallback_In','in', mDt);
    connectComponents(f3, 'Cost_LCD_Out',  'out', f5, 'KwhCost_In', 'in', mDt);
    connectComponents(f3, 'TimeFault_Out', 'out', f8, 'TimeFault_In', 'in', mSg);

    connectComponents(f4, 'GraceAlarm_Out','out', f5, 'StatusAlarm_In', 'in', mDt);
    delegateOut(f5, 'LCDVisual_Out', 'out', sysF, 'DF03_LCDVisual_Out', 'out', mSg);

    delegateOut(f4,  'DF09_EdgeTx_Out',  'out', sysF, 'DF09_EdgeToNet_Out',  'out', mDt);
    delegateIn(sysF, 'DF09_NetToCloud_In','in', f6,   'DF09_CloudRx_In',     'in',  mDt);
    delegateOut(f6,  'DF09_CloudTx_Out', 'out', sysF, 'DF09_CloudToNet_Out', 'out', mDt);
    delegateIn(sysF, 'DF09_NetToEdge_In', 'in', f4,   'DF09_EdgeRx_In',      'in',  mDt);

    connectComponents(f6, 'ValidData_Out', 'out', f7, 'Telemetry_In', 'in', mDt);
    connectComponents(f7, 'AuthCmd_Out',   'out', f6, 'AuthCmd_In', 'in', mDt);

    delegateIn(sysF, 'DF01_PemilikCmd_In', 'in', f7, 'PemilikInput_In', 'in', mDt);
    delegateOut(f7, 'PemilikReport_Out', 'out', sysF, 'DF02_PemilikReport_Out', 'out', mDt);
    delegateIn(sysF, 'DF05_PenghuniAuth_In', 'in', f7, 'PenghuniAuth_In', 'in', mDt);
    delegateOut(f7, 'PenghuniWeb_Out', 'out', sysF, 'DF04_PenghuniWeb_Out', 'out', mDt);

    delegateIn(sysF, 'DF06_TechLocal_In', 'in', f8, 'TechInput_In', 'in', mDt);
    delegateOut(f8, 'DiagOut', 'out', sysF, 'DF07_Diag_Out', 'out', mSg);
    connectComponents(f8, 'CfgOtaWipe_Out', 'out', f4, 'CfgOtaWipe_In', 'in', mDt);
    connectComponents(f4, 'DiagNet_Out',    'out', f8, 'NetStat_In', 'in', mDt);
    connectComponents(f8, 'ErrCodeLCD_Out', 'out', f5, 'ErrCode_In', 'in', mDt);
    connectComponents(f8, 'LocalReset_Out', 'out', f2, 'LocalReset_In', 'in', mSg);

    % Delegasi internal tiap F1..F8 ke 25 Sub-Fungsi F1.1..F8.4
    % F1 -> F1.3 -> F1.1 -> F1.2
    f11 = funcMap('F1.1'); f12 = funcMap('F1.2'); f13 = funcMap('F1.3');
    delegateIn(f1, 'AC_In', 'physical', f13, 'AC_In', 'physical', mEn);
    connectComponents(f13, 'AC_Protected', 'physical', f11, 'AC_In', 'physical', mEn);
    connectComponents(f11, 'RawFrame_Out', 'out', f12, 'RawFrame_In', 'in', mDt);
    delegateOut(f11, 'AC_Protected_Out', 'physical', f1, 'AC_Protected_Out', 'physical', mEn);
    delegateOut(f12, 'Sample_F3_Out', 'out', f1, 'Sample_F3_Out', 'out', mDt);
    delegateOut(f12, 'Curr_F2_Out',   'out', f1, 'Curr_F2_Out',   'out', mDt);
    delegateOut(f12, 'RealTime_F5_Out','out',f1, 'RealTime_F5_Out','out', mDt);
    delegateOut(f12, 'SensorFault_Out','out',f1, 'SensorFault_Out','out', mSg);
    connectComponents(f13, 'BarrierMaterial_Out', 'out', f12, 'BarrierStat_In', 'in', mMat);
    delegateOut(f13, 'PwrLoss_F4_Out', 'out', f1, 'PwrLoss_F4_Out', 'out', mSg);
    delegateOut(f13, 'SealProt_Out',   'out', f1, 'SealProt_Out',   'out', mMat);

    % F2 -> F2.1, F2.2, F2.3
    f21 = funcMap('F2.1'); f22 = funcMap('F2.2'); f23 = funcMap('F2.3');
    delegateIn(f2, 'AC_In', 'physical', f21, 'AC_In', 'physical', mEn);
    delegateOut(f21, 'AC_Controlled_Out', 'physical', f2, 'AC_Controlled_Out', 'physical', mEn);
    delegateIn(f2, 'RelayCmd_In', 'in', f21, 'RelayCmd_In', 'in', mSg);
    delegateIn(f2, 'ActualCurr_In', 'in', f22, 'ActualCurr_In', 'in', mDt);
    delegateIn(f2, 'ActualCurr_In', 'in', f23, 'ActualCurr_In', 'in', mDt);
    connectComponents(f21, 'OpenExec_Out', 'out', f22, 'OpenExec_In', 'in', mSg);
    connectComponents(f23, 'TripCmd_Out', 'out', f21, 'TripCmd_In', 'in', mSg);
    delegateIn(f2, 'LocalReset_In', 'in', f23, 'LocalReset_In', 'in', mSg);
    delegateOut(f21, 'SwitchStat_Out', 'out', f2, 'SwitchStat_Out', 'out', mDt);
    delegateOut(f22, 'WeldFault_Out',  'out', f2, 'WeldFault_Out',  'out', mSg);
    delegateOut(f23, 'TripLCD_Out',    'out', f2, 'TripLCD_Out',    'out', mDt);

    % F3 -> F3.1, F3.2, F3.3
    f31 = funcMap('F3.1'); f32 = funcMap('F3.2'); f33 = funcMap('F3.3');
    delegateIn(f3, 'Sample_In', 'in', f31, 'Sample_In', 'in', mDt);
    delegateIn(f3, 'NTP_In', 'in', f33, 'NTP_In', 'in', mDt);
    delegateIn(f3, 'TimeFallback_In', 'in', f33, 'Fallback_In', 'in', mDt);
    connectComponents(f33, 'WIB_Clock_Out', 'out', f31, 'WIB_Clock_In', 'in', mDt);
    connectComponents(f31, 'Kwh_Out', 'out', f32, 'Kwh_In', 'in', mDt);
    delegateOut(f31, 'EnergyTime_Out', 'out', f3, 'EnergyTime_Out', 'out', mDt);
    delegateOut(f32, 'Cost_LCD_Out',   'out', f3, 'Cost_LCD_Out',   'out', mDt);
    delegateOut(f33, 'TimeFault_Out',  'out', f3, 'TimeFault_Out',  'out', mSg);

    % F4 -> F4.1, F4.2, F4.3, F4.4
    f41 = funcMap('F4.1'); f42 = funcMap('F4.2'); f43 = funcMap('F4.3'); f44 = funcMap('F4.4');
    delegateIn(f4, 'PwrLoss_In', 'in', f41, 'PwrLoss_In', 'in', mSg);
    delegateIn(f4, 'EnergyTime_In', 'in', f41, 'EnergyTime_In', 'in', mDt);
    delegateIn(f4, 'SwitchStat_In', 'in', f41, 'SwitchStat_In', 'in', mDt);
    delegateIn(f4, 'CfgOtaWipe_In', 'in', f41, 'CfgOtaWipe_In', 'in', mDt);
    delegateIn(f4, 'DF09_EdgeRx_In', 'in', f42, 'DF09_EdgeRx_In', 'in', mDt);
    connectComponents(f41, 'StoredCtx_Out', 'out', f42, 'StoredCtx_In', 'in', mDt);
    connectComponents(f42, 'CmdPacket_Out', 'out', f43, 'CmdPacket_In', 'in', mDt);
    connectComponents(f43, 'AuditLog_Out',  'out', f41, 'AuditLog_In', 'in', mDt);
    connectComponents(f41, 'Heartbeat_Out', 'out', f44, 'Heartbeat_In', 'in', mSg);
    connectComponents(f44, 'Recovery_Out',  'out', f41, 'Recovery_In', 'in', mSg);
    delegateOut(f42, 'DF09_EdgeTx_Out', 'out', f4, 'DF09_EdgeTx_Out', 'out', mDt);
    delegateOut(f42, 'TimeFallback_Out','out', f4, 'TimeFallback_Out','out', mDt);
    delegateOut(f42, 'DiagNet_Out',     'out', f4, 'DiagNet_Out',     'out', mDt);
    delegateOut(f43, 'RelayCmd_Out',    'out', f4, 'RelayCmd_Out',    'out', mSg);
    delegateOut(f43, 'GraceAlarm_Out',  'out', f4, 'GraceAlarm_Out',  'out', mDt);

    % F5 -> F5.1, F5.2
    f51 = funcMap('F5.1'); f52 = funcMap('F5.2');
    delegateIn(f5, 'Metrics_In', 'in', f51, 'Metrics_In', 'in', mDt);
    delegateIn(f5, 'KwhCost_In', 'in', f51, 'KwhCost_In', 'in', mDt);
    delegateIn(f5, 'StatusAlarm_In', 'in', f52, 'StatusAlarm_In', 'in', mDt);
    delegateIn(f5, 'TripFault_In',   'in', f52, 'TripFault_In',   'in', mDt);
    delegateIn(f5, 'ErrCode_In',     'in', f52, 'ErrCode_In',     'in', mDt);
    connectComponents(f51, 'PageSlot_Out', 'out', f52, 'PageSlot_In', 'in', mSg);
    delegateOut(f52, 'LCDVisual_Out', 'out', f5, 'LCDVisual_Out', 'out', mSg);

    % F6 -> F6.1, F6.2
    f61 = funcMap('F6.1'); f62 = funcMap('F6.2');
    delegateIn(f6, 'DF09_CloudRx_In', 'in', f61, 'DF09_CloudRx_In', 'in', mDt);
    delegateIn(f6, 'AuthCmd_In',      'in', f61, 'AuthCmd_In',      'in', mDt);
    connectComponents(f61, 'ValidRows_Out', 'out', f62, 'ValidRows_In', 'in', mDt);
    delegateOut(f61, 'DF09_CloudTx_Out','out', f6, 'DF09_CloudTx_Out','out', mDt);
    delegateOut(f62, 'ValidData_Out',   'out', f6, 'ValidData_Out',   'out', mDt);

    % F7 -> F7.1, F7.2, F7.3, F7.4
    f71 = funcMap('F7.1'); f72 = funcMap('F7.2'); f73 = funcMap('F7.3'); f74 = funcMap('F7.4');
    delegateIn(f7, 'PemilikInput_In',  'in', f74, 'PemilikInput_In',  'in', mDt);
    delegateIn(f7, 'PenghuniAuth_In',  'in', f74, 'PenghuniAuth_In',  'in', mDt);
    delegateIn(f7, 'Telemetry_In',     'in', f71, 'Telemetry_In',     'in', mDt);
    connectComponents(f74, 'TariffVacantAction_Out', 'out', f71, 'Action_In', 'in', mDt);
    connectComponents(f74, 'BillingStatus_Out',      'out', f72, 'BillingStatus_In', 'in', mDt);
    connectComponents(f71, 'TariffPolicy_Out',       'out', f72, 'TariffPolicy_In', 'in', mDt);
    connectComponents(f72, 'TriggerCmd_Out',         'out', f73, 'TriggerCmd_In', 'in', mDt);
    connectComponents(f73, 'UIAlerts_Out',           'out', f74, 'UIAlerts_In', 'in', mDt);
    delegateOut(f73, 'AuthCmd_Out',      'out', f7, 'AuthCmd_Out',      'out', mDt);
    delegateOut(f74, 'PemilikReport_Out','out', f7, 'PemilikReport_Out','out', mDt);
    delegateOut(f74, 'PenghuniWeb_Out',  'out', f7, 'PenghuniWeb_Out',  'out', mDt);

    % F8 -> F8.1, F8.2, F8.3, F8.4
    f81 = funcMap('F8.1'); f82 = funcMap('F8.2'); f83 = funcMap('F8.3'); f84 = funcMap('F8.4');
    delegateIn(f8, 'TechInput_In',   'in', f81, 'TechInput_In',   'in', mDt);
    delegateIn(f8, 'SealProt_In',    'in', f81, 'SealProt_In',    'in', mMat);
    delegateIn(f8, 'SensorFault_In', 'in', f82, 'SensorFault_In', 'in', mSg);
    delegateIn(f8, 'RelayFault_In',  'in', f82, 'RelayFault_In',  'in', mSg);
    delegateIn(f8, 'TimeFault_In',   'in', f82, 'TimeFault_In',   'in', mSg);
    delegateIn(f8, 'NetStat_In',     'in', f82, 'NetStat_In',     'in', mDt);
    connectComponents(f81, 'DiagTrig_Out', 'out', f82, 'DiagTrig_In', 'in', mSg);
    connectComponents(f81, 'FwPkg_Out',    'out', f83, 'FwPkg_In',    'in', mDt);
    connectComponents(f83, 'WipeAuth_Out', 'out', f84, 'WipeAuth_In', 'in', mDt);
    delegateOut(f84, 'CfgOtaWipe_Out', 'out', f8, 'CfgOtaWipe_Out', 'out', mDt);
    delegateOut(f82, 'DiagOut',        'out', f8, 'DiagOut',        'out', mSg);
    delegateOut(f82, 'ErrCodeLCD_Out', 'out', f8, 'ErrCodeLCD_Out', 'out', mDt);
    delegateOut(f81, 'LocalReset_Out', 'out', f8, 'LocalReset_Out', 'out', mSg);

    % Layout tiap tingkat
    for k = 1:size(mainDefs, 1)
        fcLayout = funcMap(mainDefs{k,1});
        fcLayout.Architecture.layout();
    end
    sysF.Architecture.layout();
    rootArch.layout();

    % View 1: Arsitektur Fungsional & 4 Swimlane (Native GroupBy)
    import systemcomposer.query.*;
    qFunc = HasStereotype(IsStereotypeDerivedFrom('SPM_Profile.FunctionalBlock')) & ...
            (Property('SPM_Profile.FunctionalBlock.IsLeafFunction') == 'true');
    mf.createView('V1_Functional_4_Swimlane', ...
        'Select', qFunc, ...
        'GroupBy', 'SPM_Profile.FunctionalBlock.Swimlane', ...
        'Color', 'lightblue');

    mf.save();
end

%% ========================================================================
%% 4. MODEL ARSITEKTUR FISIK (SPM_Physical.slx)
%% ========================================================================
function [mp, physMap] = buildPhysicalModel()
    mp = systemcomposer.createModel('SPM_Physical');
    mp.linkDictionary('SPM_Interfaces.sldd');
    mp.applyProfile('SPM_Profile');
    rootArch = mp.Architecture;

    physMap = containers.Map();

    % Entitas Eksternal EXT-01..EXT-07 di root
    extSpecs = getExternalEntitySpecs();
    for k = 1:numel(extSpecs)
        s = extSpecs(k);
        c = rootArch.addComponent(s.BlockName);
        applyExtProps(c, s);
        physMap(s.ID) = c;
    end

    % Wrapper batas sistem fisik SYS -> S1 / S2 -> P01..P20
    sysP = rootArch.addComponent('SYS_SmartPowerSystem');
    sysP.applyStereotype('SPM_Profile.HardwareComponent');
    sysP.setProperty('SPM_Profile.HardwareComponent.ElementID',         'SYS');
    sysP.setProperty('SPM_Profile.HardwareComponent.ComponentCategory', 'SPM_CategoryEnum.System');
    sysP.setProperty('SPM_Profile.HardwareComponent.SubsystemID',       'SPM_SubsystemEnum.SYS');
    sysP.setProperty('SPM_Profile.HardwareComponent.COTS_TRL',          '9');
    sysP.setProperty('SPM_Profile.HardwareComponent.Integration_TRL',   '5');
    sysP.setProperty('SPM_Profile.HardwareComponent.UnitCostIDR',       '736053');
    sysP.setProperty('SPM_Profile.HardwareComponent.VoltageZone',       'SPM_VoltageZoneEnum.System_Boundary');
    sysP.setProperty('SPM_Profile.HardwareComponent.InHVIsolationView', 'false');
    physMap('SYS') = sysP;

    s1 = sysP.Architecture.addComponent('S1_UnitKamarEdge');
    s1.applyStereotype('SPM_Profile.HardwareComponent');
    s1.setProperty('SPM_Profile.HardwareComponent.ElementID',         'S1');
    s1.setProperty('SPM_Profile.HardwareComponent.ComponentCategory', 'SPM_CategoryEnum.Subsystem');
    s1.setProperty('SPM_Profile.HardwareComponent.SubsystemID',       'SPM_SubsystemEnum.S1_Edge');
    s1.setProperty('SPM_Profile.HardwareComponent.COTS_TRL',          '9');
    s1.setProperty('SPM_Profile.HardwareComponent.Integration_TRL',   '5');
    s1.setProperty('SPM_Profile.HardwareComponent.UnitCostIDR',       '349000');
    s1.setProperty('SPM_Profile.HardwareComponent.VoltageZone',       'SPM_VoltageZoneEnum.System_Boundary');
    s1.setProperty('SPM_Profile.HardwareComponent.InHVIsolationView', 'false');
    physMap('S1') = s1;

    s2 = sysP.Architecture.addComponent('S2_SubsistemCloud');
    s2.applyStereotype('SPM_Profile.CloudService');
    s2.setProperty('SPM_Profile.CloudService.ElementID',         'S2');
    s2.setProperty('SPM_Profile.CloudService.ComponentCategory', 'SPM_CategoryEnum.Subsystem');
    s2.setProperty('SPM_Profile.CloudService.SubsystemID',       'SPM_SubsystemEnum.S2_Cloud');
    s2.setProperty('SPM_Profile.CloudService.COTS_TRL',          '9');
    s2.setProperty('SPM_Profile.CloudService.Integration_TRL',   '6');
    s2.setProperty('SPM_Profile.CloudService.UnitCostIDR',       '255053');
    s2.setProperty('SPM_Profile.CloudService.IsSPOF',            'true');
    s2.setProperty('SPM_Profile.CloudService.VoltageZone',       'SPM_VoltageZoneEnum.Cloud_VPS');
    s2.setProperty('SPM_Profile.CloudService.InHVIsolationView', 'false');
    physMap('S2') = s2;

    % 20 Komponen Fisik P01..P20 (total BOM S1 = Rp349.000, Cloud S2 = Rp255.053)
    compSpecs = { ...
      % ID, ParentKey, SubEnum, BlockName, Stereotype, CategoryEnum, COTS_TRL, Int_TRL, CostIDR, IsSPOF, MaxA, CreepMM, IsoVAC, ZoneEnum, CritPath, InHVView
      'P01','S1','SPM_SubsystemEnum.S1_Edge','P01_InputSurgeFuseEnclosure',    'HardwareComponent','SPM_CategoryEnum.Hardware',         9,5,101000,false,16.0, 6.0,2500,'SPM_VoltageZoneEnum.HV_220VAC',       false,true;  ...
      'P02','S1','SPM_SubsystemEnum.S1_Edge','P02_IsolatedSMPSPowerLoss',      'HardwareComponent','SPM_CategoryEnum.Hardware',         9,5, 50000,true,  0.6, 6.0,3000,'SPM_VoltageZoneEnum.IsolationBarrier',false,false; ...
      'P03','S1','SPM_SubsystemEnum.S1_Edge','P03_ACMeteringSensorBL0942',     'Sensor',           'SPM_CategoryEnum.Sensor',           9,5, 38000,false,16.0, 6.0,5000,'SPM_VoltageZoneEnum.IsolationBarrier',true, true;  ...
      'P04','S1','SPM_SubsystemEnum.S1_Edge','P04_PowerRelayActuatorHF115F',   'Actuator',         'SPM_CategoryEnum.Actuator',         9,5, 24000,true, 16.0,10.0,5000,'SPM_VoltageZoneEnum.IsolationBarrier',true, true;  ...
      'P05','S1','SPM_SubsystemEnum.S1_Edge','P05_MCUPlatformESP32S3',         'HardwareComponent','SPM_CategoryEnum.Hardware',         9,5, 62000,true,  1.0, 0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       true, true;  ...
      'P06','S1','SPM_SubsystemEnum.S1_Edge','P06_BatteryBackedRTC_DS3231',    'HardwareComponent','SPM_CategoryEnum.Hardware',         9,6, 32000,false, 0.1, 0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       false,true;  ...
      'P07','S1','SPM_SubsystemEnum.S1_Edge','P07_LocalDisplayProtectedHMI',   'HardwareComponent','SPM_CategoryEnum.Hardware',         9,6, 42000,false, 0.2, 0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       true, true;  ...
      'P08','S1','SPM_SubsystemEnum.S1_Edge','P08_MeteringAcquisitionTask',    'EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   true, false; ...
      'P09','S1','SPM_SubsystemEnum.S1_Edge','P09_EnergyCycleCostTimeEngine',  'EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   false,false; ...
      'P10','S1','SPM_SubsystemEnum.S1_Edge','P10_OverloadClosedLoopEngine',   'EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   true, false; ...
      'P11','S1','SPM_SubsystemEnum.S1_Edge','P11_SecurityIdempotencyFailSafe','EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   true, false; ...
      'P12','S1','SPM_SubsystemEnum.S1_Edge','P12_PersistenceFIFOMQTTSync',    'EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,5,     0,true,  0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   true, false; ...
      'P13','S1','SPM_SubsystemEnum.S1_Edge','P13_CommissioningOTARollbackMgr','EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   false,false; ...
      'P14','S1','SPM_SubsystemEnum.S1_Edge','P14_DiagnosticsLocalLCDManager', 'EmbeddedSoftware', 'SPM_CategoryEnum.EmbeddedSoftware', 6,6,     0,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Embedded_RTOS',   true, false; ...
      'P15','S2','SPM_SubsystemEnum.S2_Cloud','P15_MQTTBrokerEMQX',             'CloudService',     'SPM_CategoryEnum.CloudService',     9,5, 45000,true,  0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       true, false; ...
      'P16','S2','SPM_SubsystemEnum.S2_Cloud','P16_TelemetryIngestionReconcile','CloudService',     'SPM_CategoryEnum.CloudService',     7,6, 40000,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       true, false; ...
      'P17','S2','SPM_SubsystemEnum.S2_Cloud','P17_BillingTariffVacantGraceEngine','CloudService',  'SPM_CategoryEnum.CloudService',     7,6, 45000,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       true, false; ...
      'P18','S2','SPM_SubsystemEnum.S2_Cloud','P18_RBACAuthRESTWSServer',       'CloudService',     'SPM_CategoryEnum.CloudService',     7,6, 40000,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       true, false; ...
      'P19','S2','SPM_SubsystemEnum.S2_Cloud','P19_TimescalePostgreSQLDB',      'CloudService',     'SPM_CategoryEnum.CloudService',     9,6, 55053,true,  0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       false,false; ...
      'P20','S2','SPM_SubsystemEnum.S2_Cloud','P20_WebDashboardUI',             'CloudService',     'SPM_CategoryEnum.CloudService',     7,6, 30000,false, 0.0, 0.0,   0,'SPM_VoltageZoneEnum.Cloud_VPS',       true, false  ...
    };

    for k = 1:size(compSpecs, 1)
        pId    = compSpecs{k,1};
        subId  = compSpecs{k,2};
        parent = physMap(subId);
        blk    = parent.Architecture.addComponent(compSpecs{k,4});
        stFQN  = ['SPM_Profile.' compSpecs{k,5}];
        blk.applyStereotype(stFQN);
        blk.setProperty([stFQN '.ElementID'],           pId);
        blk.setProperty([stFQN '.SubsystemID'],         compSpecs{k,3});
        blk.setProperty([stFQN '.ComponentCategory'],   compSpecs{k,6});
        blk.setProperty([stFQN '.IsPrimaryComponent'],  'true');
        blk.setProperty([stFQN '.COTS_TRL'],            num2str(compSpecs{k,7}));
        blk.setProperty([stFQN '.Integration_TRL'],     num2str(compSpecs{k,8}));
        blk.setProperty([stFQN '.UnitCostIDR'],         num2str(compSpecs{k,9}));
        blk.setProperty([stFQN '.IsSPOF'],              boolStr(compSpecs{k,10}));
        blk.setProperty([stFQN '.MaxCurrentA'],         num2str(compSpecs{k,11}));
        blk.setProperty([stFQN '.CreepageMM'],          num2str(compSpecs{k,12}));
        blk.setProperty([stFQN '.IsolationVAC'],        num2str(compSpecs{k,13}));
        blk.setProperty([stFQN '.VoltageZone'],         compSpecs{k,14});
        blk.setProperty([stFQN '.InCriticalCutoffPath'],boolStr(compSpecs{k,15}));
        blk.setProperty([stFQN '.InHVIsolationView'],   boolStr(compSpecs{k,16}));
        physMap(pId) = blk;
    end

    % 6 Subkomponen Level-4 pada P02 & P05
    subCompSpecs = { ...
        'P02.1','P02','P02_1_SMPS_HLKPM01_LDO',        'HardwareComponent',9,5,true, 6.0,3000,'SPM_VoltageZoneEnum.IsolationBarrier',false,true;  ...
        'P02.2','P02','P02_2_HoldUpPowerLossISR',      'HardwareComponent',9,5,false,0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       false,true;  ...
        'P05.1','P05','P05_1_DualCoreLX7_HWHMAC',      'HardwareComponent',9,5,true, 0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       true, false; ...
        'P05.2','P05','P05_2_AESXTSFlash8MB',          'HardwareComponent',9,5,true, 0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       true, false; ...
        'P05.3','P05','P05_3_WiFi24GHzSTASoftAP',      'HardwareComponent',9,5,false,0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       true, false; ...
        'P05.4','P05','P05_4_HardwareWatchdog10s',     'HardwareComponent',9,5,false,0.0,   0,'SPM_VoltageZoneEnum.LV_3V3_5V',       false,false  ...
    };
    for k = 1:size(subCompSpecs, 1)
        scId   = subCompSpecs{k,1};
        pParent = physMap(subCompSpecs{k,2});
        scBlk  = pParent.Architecture.addComponent(subCompSpecs{k,3});
        stFQN  = ['SPM_Profile.' subCompSpecs{k,4}];
        scBlk.applyStereotype(stFQN);
        scBlk.setProperty([stFQN '.ElementID'],           scId);
        scBlk.setProperty([stFQN '.ComponentCategory'],   'SPM_CategoryEnum.Subcomponent');
        scBlk.setProperty([stFQN '.SubsystemID'],         'SPM_SubsystemEnum.S1_Edge');
        scBlk.setProperty([stFQN '.IsPrimaryComponent'],  'false');
        scBlk.setProperty([stFQN '.COTS_TRL'],            num2str(subCompSpecs{k,5}));
        scBlk.setProperty([stFQN '.Integration_TRL'],     num2str(subCompSpecs{k,6}));
        scBlk.setProperty([stFQN '.IsSPOF'],              boolStr(subCompSpecs{k,7}));
        scBlk.setProperty([stFQN '.CreepageMM'],          num2str(subCompSpecs{k,8}));
        scBlk.setProperty([stFQN '.IsolationVAC'],        num2str(subCompSpecs{k,9}));
        scBlk.setProperty([stFQN '.VoltageZone'],         subCompSpecs{k,10});
        scBlk.setProperty([stFQN '.InCriticalCutoffPath'],boolStr(subCompSpecs{k,11}));
        scBlk.setProperty([stFQN '.InHVIsolationView'],   boolStr(subCompSpecs{k,12}));
        physMap(scId) = scBlk;
    end

    % Koneksi Root: EXT01..07 <-> SYS_SmartPowerSystem (CTX-01 & IF-01..08)
    dLive   = mp.InterfaceDictionary;
    if01    = dLive.getInterface('IF_01_AC_220V');
    if02    = dLive.getInterface('IF_02_UART_Opto_9600');
    if03    = dLive.getInterface('IF_03_GPIO_Opto_PowerLoss');
    if04    = dLive.getInterface('IF_04_I2C_RTC_LCD_GPIO');
    if05    = dLive.getInterface('IF_05_MQTT_TLS_8883');
    if06    = dLive.getInterface('IF_06_NTP_UDP_123');
    if07    = dLive.getInterface('IF_07_HTTPS_TLS13_WSS');
    if08    = dLive.getInterface('IF_08_HMI_LCD_SoftAP');
    ifDc    = dLive.getInterface('IF_INT_DC_Power_LV');
    ifRtos  = dLive.getInterface('IF_INT_Edge_RTOS_Data');
    ifCloud = dLive.getInterface('IF_INT_Cloud_Docker_RPC');

    connectComponents(physMap('EXT-04'), 'IF01_AC220V_Out', 'physical', sysP, 'IF01_PLN_In', 'physical', if01);
    connectComponents(sysP, 'IF01_Load_Out', 'physical', physMap('EXT-05'), 'IF01_Load_In', 'physical', if01);
    connectComponents(physMap('EXT-01'), 'IF07_Pemilik_Out', 'out', sysP, 'IF07_Pemilik_In', 'in', if07);
    connectComponents(sysP, 'IF07_Pemilik_Out', 'out', physMap('EXT-01'), 'IF07_Pemilik_In', 'in', if07);
    connectComponents(sysP, 'IF08_LCD_Out', 'out', physMap('EXT-02'), 'IF08_LCD_In', 'in', if08);
    connectComponents(physMap('EXT-02'), 'IF07_Penghuni_Out', 'out', sysP, 'IF07_Penghuni_In', 'in', if07);
    connectComponents(sysP, 'IF07_Penghuni_Out', 'out', physMap('EXT-02'), 'IF07_Penghuni_In', 'in', if07);
    connectComponents(physMap('EXT-03'), 'IF08_Tech_Out', 'out', sysP, 'IF08_Tech_In', 'in', if08);
    connectComponents(physMap('EXT-03'), 'IF08_Btn_Out',  'out', sysP, 'IF08_Btn_In',  'in', if08);
    connectComponents(sysP, 'IF08_Diag_Out', 'out', physMap('EXT-03'), 'IF08_Diag_In', 'in', if08);
    connectComponents(physMap('EXT-06'), 'IF06_NTP_Out', 'out', physMap('EXT-07'), 'IF06_NTP_In', 'in', if06);
    connectComponents(physMap('EXT-07'), 'IF06_NetToEdge_Out', 'out', sysP, 'IF06_NTP_In', 'in', if06);
    % Jalur tunggal simetris dua arah IF-05 melewati EXT-07 (patuh PBD-01 & N2-01)
    connectComponents(sysP, 'IF05_EdgeToNet_Out', 'out', physMap('EXT-07'), 'IF05_EdgeTx_In', 'in', if05);
    connectComponents(physMap('EXT-07'), 'IF05_NetToCloud_Out', 'out', sysP, 'IF05_NetToCloud_In', 'in', if05);
    connectComponents(sysP, 'IF05_CloudToNet_Out', 'out', physMap('EXT-07'), 'IF05_CloudTx_In', 'in', if05);
    connectComponents(physMap('EXT-07'), 'IF05_NetToEdge_Out', 'out', sysP, 'IF05_NetToEdge_In', 'in', if05);

    % Delegasi SYS <-> S1 dan S2 (0 jalur duplikat melangkahi EXT-07)
    delegateIn(sysP,  'IF01_PLN_In',       'physical', s1, 'IF01_PLN_In',      'physical', if01);
    delegateOut(s1,   'IF01_Load_Out',     'physical', sysP, 'IF01_Load_Out',  'physical', if01);
    delegateOut(s1,   'IF08_LCD_Out',      'out',      sysP, 'IF08_LCD_Out',   'out',      if08);
    delegateIn(sysP,  'IF08_Tech_In',      'in',       s1, 'IF08_Tech_In',     'in',       if08);
    delegateIn(sysP,  'IF08_Btn_In',       'in',       s1, 'IF08_Btn_In',      'in',       if08);
    delegateOut(s1,   'IF08_Diag_Out',     'out',      sysP, 'IF08_Diag_Out',  'out',      if08);
    delegateIn(sysP,  'IF06_NTP_In',       'in',       s1, 'IF06_NTP_In',      'in',       if06);
    delegateOut(s1,   'IF05_EdgeTx_Out',   'out',      sysP, 'IF05_EdgeToNet_Out','out',     if05);
    delegateIn(sysP,  'IF05_NetToEdge_In', 'in',       s1, 'IF05_EdgeRx_In',   'in',       if05);
    delegateIn(sysP,  'IF05_NetToCloud_In','in',       s2, 'IF05_BrokerRx_In', 'in',       if05);
    delegateOut(s2,   'IF05_BrokerTx_Out', 'out',      sysP, 'IF05_CloudToNet_Out','out',    if05);
    delegateIn(sysP,  'IF07_Pemilik_In',   'in',       s2, 'IF07_Pemilik_In',  'in',       if07);
    delegateOut(s2,   'IF07_Pemilik_Out',  'out',      sysP, 'IF07_Pemilik_Out','out',     if07);
    delegateIn(sysP,  'IF07_Penghuni_In',  'in',       s2, 'IF07_Penghuni_In', 'in',       if07);
    delegateOut(s2,   'IF07_Penghuni_Out', 'out',      sysP, 'IF07_Penghuni_Out','out',    if07);

    % Koneksi Internal S1 (P01..P14) mengikuti PBD-01, PBD-02 & N2-01
    p01=physMap('P01'); p02=physMap('P02'); p03=physMap('P03'); p04=physMap('P04');
    p05=physMap('P05'); p06=physMap('P06'); p07=physMap('P07'); p08=physMap('P08');
    p09=physMap('P09'); p10=physMap('P10'); p11=physMap('P11'); p12=physMap('P12');
    p13=physMap('P13'); p14=physMap('P14');

    % Jalur Daya HV 220 VAC (IF-01)
    delegateIn(s1, 'IF01_PLN_In', 'physical', p01, 'IF01_PLN_In', 'physical', if01);
    connectComponents(p01, 'IF01_SMPS_Out',  'physical', p02, 'IF01_AC_In',      'physical', if01);
    connectComponents(p01, 'IF01_Meter_Out', 'physical', p03, 'IF01_Meter_In',   'physical', if01);
    connectComponents(p03, 'IF01_Relay_Out', 'physical', p04, 'IF01_Relay_In',   'physical', if01);
    delegateOut(p04, 'IF01_Load_Out', 'physical', s1, 'IF01_Load_Out', 'physical', if01);

    % Jalur Catu DC Terisolasi 3.3V / 5V (IF-INT-DC)
    connectComponents(p02, 'DC_5V_Relay_Out', 'physical', p04, 'DC_5V_Coil_In', 'physical', ifDc);
    connectComponents(p02, 'DC_5V_LCD_Out',   'physical', p07, 'DC_5V_LCD_In',  'physical', ifDc);
    connectComponents(p02, 'DC_3V3_Sens_Out', 'physical', p03, 'DC_3V3_LV_In',  'physical', ifDc);
    connectComponents(p02, 'DC_3V3_MCU_Out',  'physical', p05, 'DC_3V3_MCU_In', 'physical', ifDc);
    connectComponents(p02, 'DC_3V3_RTC_Out',  'physical', p06, 'DC_3V3_RTC_In', 'physical', ifDc);

    % Jalur Sinyal & Data Terisolasi (IF-02, IF-03, IF-04)
    connectComponents(p03, 'IF02_UART_Out',   'out', p08, 'IF02_UART_In',  'in', if02);
    connectComponents(p08, 'IF02_Req_Out',    'out', p03, 'IF02_Req_In',   'in', if02);
    connectComponents(p02, 'IF03_PwrLoss_Out','out', p12, 'IF03_PwrLoss_In','in',if03);
    connectComponents(p10, 'IF03_TripOpto_Out','out',p04, 'IF03_Trip_In',  'in', if03);
    connectComponents(p11, 'IF03_AuthOpto_Out','out',p04, 'IF03_Auth_In',  'in', if03);

    connectComponents(p06, 'IF04_RTC_Out',    'out', p09, 'IF04_RTC_In',   'in', if04);
    connectComponents(p09, 'IF04_RTCSync_Out','out', p06, 'IF04_Sync_In',  'in', if04);
    connectComponents(p06, 'IF04_Vbat_Out',   'out', p14, 'IF04_Vbat_In',  'in', if04);
    connectComponents(p14, 'IF04_LCD_Out',    'out', p07, 'IF04_LCD_In',   'in', if04);
    connectComponents(p07, 'IF04_Btn5s_Out',  'out', p13, 'IF04_Btn5s_In', 'in', if04);
    connectComponents(p07, 'IF04_Btn2s_Out',  'out', p14, 'IF04_Btn2s_In', 'in', if04);
    connectComponents(p01, 'IF08_SealProt_Out','out',p07, 'IF08_SealProt_In','in',if08);

    % Koneksi Internal FreeRTOS & Periferal Nyata P05 <-> P08..P14 (IF-INT-RTOS)
    connectComponents(p05, 'Core1_RTOS_Out', 'out', p08, 'Core1_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core1_RTOS_Out', 'out', p09, 'Core1_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core1_RTOS_Out', 'out', p10, 'Core1_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core1_RTOS_Out', 'out', p14, 'Core1_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core0_HMAC_Out', 'out', p11, 'Core0_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core0_HMAC_Out', 'out', p12, 'Core0_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Core0_HMAC_Out', 'out', p13, 'Core0_Exec_In', 'in', ifRtos);
    connectComponents(p05, 'Flash_NVS_Out',  'out', p11, 'Flash_NVS_In',  'in', ifRtos);
    connectComponents(p05, 'Flash_NVS_Out',  'out', p12, 'Flash_NVS_In',  'in', ifRtos);
    connectComponents(p05, 'Flash_NVS_Out',  'out', p13, 'Flash_NVS_In',  'in', ifRtos);
    connectComponents(p05, 'WDT_Reset_Out',  'out', p12, 'WDT_Reset_In',  'in', ifRtos);

    connectComponents(p08, 'ValidVIP_Out',  'out', p09, 'ValidVIP_In',   'in', ifRtos);
    connectComponents(p08, 'ValidIP_Out',   'out', p10, 'ValidIP_In',    'in', ifRtos);
    connectComponents(p08, 'DiagSens_Out',  'out', p14, 'DiagSens_In',   'in', ifRtos);
    connectComponents(p08, 'RealTimeLCD_Out','out',p14, 'RealTimeLCD_In','in', ifRtos);
    connectComponents(p09, 'KwhCost_Out',   'out', p12, 'KwhCost_In',    'in', ifRtos);
    connectComponents(p09, 'TimeValid_Out', 'out', p11, 'TimeValid_In',  'in', ifRtos);
    connectComponents(p09, 'LCDKwh_Out',    'out', p14, 'LCDKwh_In',     'in', ifRtos);
    connectComponents(p10, 'TripStat_Out',  'out', p12, 'TripStat_In',   'in', ifRtos);
    connectComponents(p10, 'WeldLCD_Out',   'out', p14, 'WeldLCD_In',    'in', ifRtos);
    connectComponents(p11, 'AckSec_Out',    'out', p12, 'AckSec_In',     'in', ifRtos);
    connectComponents(p11, 'ResetOvl_Out',  'out', p10, 'ResetOvl_In',   'in', ifRtos);
    connectComponents(p11, 'SecLCD_Out',    'out', p14, 'SecLCD_In',     'in', ifRtos);
    connectComponents(p12, 'CmdIn_Out',     'out', p11, 'CmdIn_In',      'in', ifRtos);
    connectComponents(p12, 'NetLCD_Out',    'out', p14, 'NetLCD_In',     'in', ifRtos);
    connectComponents(p13, 'CfgSave_Out',   'out', p12, 'CfgSave_In',    'in', ifRtos);
    connectComponents(p13, 'LocalRst_Out',  'out', p10, 'LocalRst_In',   'in', ifRtos);
    connectComponents(p13, 'WipeReq_Out',   'out', p11, 'WipeReq_In',    'in', ifRtos);
    connectComponents(p13, 'OTALCD_Out',    'out', p14, 'OTALCD_In',     'in', ifRtos);

    % Delegasi Eksternal & Rute Radio Wi-Fi P05 (P05.3 STA/SoftAP -> IF-05, IF-06, IF-08)
    delegateIn(s1,   'IF06_NTP_In',      'in',  p05, 'IF06_NTP_In',      'in',  if06);
    connectComponents(p05, 'IF06_NTP_Out', 'out', p09, 'IF06_NTP_In',    'in',  if06);
    connectComponents(p12, 'IF05_EdgeTx_Out','out', p05, 'IF05_EdgeTx_In','in', if05);
    delegateOut(p05, 'IF05_EdgeTx_Out',  'out', s1,  'IF05_EdgeTx_Out',  'out', if05);
    delegateIn(s1,   'IF05_EdgeRx_In',   'in',  p05, 'IF05_EdgeRx_In',   'in',  if05);
    connectComponents(p05, 'IF05_EdgeRx_Out','out', p12, 'IF05_EdgeRx_In','in',  if05);
    delegateOut(p07, 'IF08_LCD_Out',     'out', s1,  'IF08_LCD_Out',     'out', if08);
    delegateIn(s1,   'IF08_Btn_In',      'in',  p07, 'IF08_Btn_In',      'in',  if08);
    delegateOut(p07, 'IF08_Diag_Out',    'out', s1,  'IF08_Diag_Out',    'out', if08);
    delegateIn(s1,   'IF08_Tech_In',     'in',  p05, 'IF08_Tech_In',     'in',  if08);
    connectComponents(p05, 'IF08_Tech_Out','out', p13, 'IF08_Tech_In',   'in',  if08);
    connectComponents(p14, 'DiagPortal_Out','out',p13, 'DiagPortal_In',  'in',  ifRtos);

    % Delegasi Internal Level-4: P02 -> P02.1 & P02.2
    p021 = physMap('P02.1'); p022 = physMap('P02.2');
    delegateIn(p02, 'IF01_AC_In', 'physical', p021, 'AC_In', 'physical', if01);
    connectComponents(p021, 'DC_SMPS_Out', 'physical', p022, 'DC_HoldUp_In', 'physical', ifDc);
    delegateOut(p021, 'DC_5V_Relay_Out', 'physical', p02, 'DC_5V_Relay_Out', 'physical', ifDc);
    delegateOut(p021, 'DC_5V_LCD_Out',   'physical', p02, 'DC_5V_LCD_Out',   'physical', ifDc);
    delegateOut(p021, 'DC_3V3_Sens_Out', 'physical', p02, 'DC_3V3_Sens_Out', 'physical', ifDc);
    delegateOut(p022, 'DC_3V3_MCU_Out',  'physical', p02, 'DC_3V3_MCU_Out',  'physical', ifDc);
    delegateOut(p022, 'DC_3V3_RTC_Out',  'physical', p02, 'DC_3V3_RTC_Out',  'physical', ifDc);
    delegateOut(p022, 'IF03_PwrLoss_Out','out',      p02, 'IF03_PwrLoss_Out','out',      if03);

    % Delegasi Internal Level-4: P05 -> P05.1..P05.4 (jalur rekayasa nyata)
    p051 = physMap('P05.1'); p052 = physMap('P05.2');
    p053 = physMap('P05.3'); p054 = physMap('P05.4');
    delegateIn(p05, 'DC_3V3_MCU_In', 'physical', p051, 'DC_3V3_In', 'physical', ifDc);
    connectComponents(p051, 'NVS_Bus', 'out', p052, 'NVS_Bus', 'in', ifRtos);
    connectComponents(p051, 'RF_Bus',  'out', p053, 'RF_Bus',  'in', ifRtos);
    connectComponents(p051, 'WDT_Feed','out', p054, 'WDT_In',  'in', ifRtos);
    delegateOut(p051, 'Core1_RTOS_Out',  'out', p05, 'Core1_RTOS_Out',  'out', ifRtos);
    delegateOut(p051, 'Core0_HMAC_Out',  'out', p05, 'Core0_HMAC_Out',  'out', ifRtos);
    delegateOut(p052, 'Flash_NVS_Out',   'out', p05, 'Flash_NVS_Out',   'out', ifRtos);
    delegateIn(p05,  'IF05_EdgeTx_In',   'in',  p053,'IF05_EdgeTx_In',  'in',  if05);
    delegateOut(p053,'IF05_EdgeTx_Out',  'out', p05, 'IF05_EdgeTx_Out', 'out', if05);
    delegateIn(p05,  'IF05_EdgeRx_In',   'in',  p053,'IF05_EdgeRx_In',  'in',  if05);
    delegateOut(p053,'IF05_EdgeRx_Out',  'out', p05, 'IF05_EdgeRx_Out', 'out', if05);
    delegateIn(p05,  'IF06_NTP_In',      'in',  p053,'IF06_NTP_In',     'in',  if06);
    delegateOut(p053,'IF06_NTP_Out',     'out', p05, 'IF06_NTP_Out',    'out', if06);
    delegateIn(p05,  'IF08_Tech_In',     'in',  p053,'IF08_Tech_In',    'in',  if08);
    delegateOut(p053,'IF08_Tech_Out',    'out', p05, 'IF08_Tech_Out',   'out', if08);
    delegateOut(p054, 'WDT_Reset_Out',   'out', p05, 'WDT_Reset_Out',   'out', ifRtos);

    % Koneksi Internal S2 (P15..P20)
    p15=physMap('P15'); p16=physMap('P16'); p17=physMap('P17');
    p18=physMap('P18'); p19=physMap('P19'); p20=physMap('P20');

    delegateIn(s2,  'IF05_BrokerRx_In', 'in',  p15, 'IF05_BrokerRx_In', 'in',  if05);
    delegateOut(p15,'IF05_BrokerTx_Out','out', s2,  'IF05_BrokerTx_Out','out', if05);
    connectComponents(p15, 'Ingest_Out',   'out', p16, 'Broker_In',    'in', ifCloud);
    connectComponents(p16, 'BrokerCmd_Out','out', p15, 'BrokerCmd_In', 'in', ifCloud);
    connectComponents(p16, 'TSDBWrite_Out','out', p19, 'Ingest_In',    'in', ifCloud);
    connectComponents(p16, 'Reconcile_Out','out', p17, 'AckReconc_In', 'in', ifCloud);
    connectComponents(p16, 'AlertAPI_Out', 'out', p18, 'AlertIngest_In','in',ifCloud);
    connectComponents(p17, 'CmdIssue_Out', 'out', p16, 'CmdExpect_In', 'in', ifCloud);
    connectComponents(p17, 'BillWrite_Out','out', p19, 'BillTx_In',    'in', ifCloud);
    connectComponents(p19, 'QueryData_Out','out', p17, 'QueryData_In', 'in', ifCloud);
    connectComponents(p19, 'APIRead_Out',  'out', p18, 'DBRead_In',    'in', ifCloud);
    connectComponents(p18, 'AuditLog_Out', 'out', p19, 'AuditLog_In',  'in', ifCloud);
    connectComponents(p17, 'AlertAPI_Out', 'out', p18, 'Alert_In',     'in', ifCloud);
    connectComponents(p18, 'ActionEng_Out','out', p17, 'Action_In',    'in', ifCloud);
    connectComponents(p18, 'WSS_JSON_Out', 'out', p20, 'API_In',       'in', ifCloud);
    connectComponents(p20, 'REST_Req_Out', 'out', p18, 'UI_Req_In',    'in', ifCloud);
    delegateIn(s2,  'IF07_Pemilik_In',  'in',  p20, 'IF07_Pemilik_In',  'in',  if07);
    delegateOut(p20,'IF07_Pemilik_Out', 'out', s2,  'IF07_Pemilik_Out', 'out', if07);
    delegateIn(s2,  'IF07_Penghuni_In', 'in',  p20, 'IF07_Penghuni_In', 'in',  if07);
    delegateOut(p20,'IF07_Penghuni_Out','out', s2,  'IF07_Penghuni_Out','out', if07);

    % Layout seluruh level
    p02.Architecture.layout();
    p05.Architecture.layout();
    s1.Architecture.layout();
    s2.Architecture.layout();
    sysP.Architecture.layout();
    rootArch.layout();

    % 4 Architecture Views pada SPM_Physical.slx (total 5 Views terkelompok native)
    import systemcomposer.query.*;

    % View 2: Arsitektur Fisik Lengkap (20 Komponen Utama P01..P20, GroupBy Category)
    qPhysMain = HasStereotype(IsStereotypeDerivedFrom('SPM_Profile.SPMElement')) & ...
                (Property('SPM_Profile.SPMElement.IsPrimaryComponent') == 'true');
    mp.createView('V2_Physical_System_Hierarchy', ...
        'Select', qPhysMain, ...
        'GroupBy', 'SPM_Profile.SPMElement.ComponentCategory', ...
        'Color', 'green');

    % View 3: Isolasi & Keselamatan Tegangan Tinggi 220 VAC vs 3.3V/5V (PBD-02: 10 elemen fisik / 3 zona)
    qHV = HasStereotype(IsStereotypeDerivedFrom('SPM_Profile.SPMElement')) & ...
          (Property('SPM_Profile.SPMElement.InHVIsolationView') == 'true');
    mp.createView('V3_HV_LV_Galvanic_Isolation', ...
        'Select', qHV, ...
        'GroupBy', 'SPM_Profile.SPMElement.VoltageZone', ...
        'Color', 'orange');

    % View 4: Spotlight Alur Kritis Pemutusan & Closed-Loop Verification (SR-08,12,18,37,38)
    qCutoff = HasStereotype(IsStereotypeDerivedFrom('SPM_Profile.SPMElement')) & ...
              (Property('SPM_Profile.SPMElement.InCriticalCutoffPath') == 'true');
    mp.createView('V4_Spotlight_Cutoff_ClosedLoop', ...
        'Select', qCutoff, ...
        'GroupBy', 'SPM_Profile.SPMElement.SubsystemID', ...
        'Color', 'red');

    % View 5: Titik Kegagalan Tunggal (SPOF) & Mitigasi Arsitektur
    qSPOF = HasStereotype(IsStereotypeDerivedFrom('SPM_Profile.SPMElement')) & ...
            (Property('SPM_Profile.SPMElement.IsSPOF') == 'true');
    mp.createView('V5_SPOF_Critical_Components', ...
        'Select', qSPOF, ...
        'GroupBy', 'SPM_Profile.SPMElement.SubsystemID', ...
        'Color', 'purple');

    mp.save();
end

%% ========================================================================
%% 5. ALLOCATION SET (SPM_Allocation.mldatx — ALC-01: 28 R + 61 S = 89)
%% ========================================================================
function buildAllocations(funcMap, physMap)
    aset = systemcomposer.allocation.createAllocationSet('SPM_Allocation', 'SPM_Functional', 'SPM_Physical');
    aset.applyProfile('SPM_Profile');
    scen = aset.createScenario('ALC_01_Konsep_K1');
    try, aset.deleteScenario('Scenario 1'); catch, end

    % Matriks tepat sesuai Tabel 8.1 Alokasi Fungsi ke Komponen (ALC-01)
    alcTable = { ...
        'F1.1', {'P03'},       {'P01','P02'},                 '<= 5 detik (kontinu)',                  'SR-01, SR-13'; ...
        'F1.2', {'P08'},       {'P03','P05'},                 '<= 5 detik (tiap frame UART)',          'SR-01, SR-33'; ...
        'F1.3', {'P01'},       {'P02','P03','P04'},           'Kontinu 24/7 (pasif/protektif)',        'SR-19, SR-34, SR-35, SR-36, SR-46, SR-49'; ...
        'F2.1', {'P04'},       {'P02','P05','P11'},           'On-demand (aktuasi <= 2.0 s)',          'SR-08, SR-09, SR-12, SR-29a'; ...
        'F2.2', {'P10'},       {'P03','P04','P08'},           'On-demand (500 ms) + kontinu saat OFF', 'SR-08'; ...
        'F2.3', {'P10'},       {'P04','P05','P08','P12'},     'Kontinu / evaluasi > 3.0 s (jendela 5m)','SR-41a, SR-41b'; ...
        'F3.1', {'P09'},       {'P05','P06','P08','P12'},     '<= 5 detik & Bulanan Tgl 10 00:00 WIB', 'SR-02, SR-03, SR-49'; ...
        'F3.2', {'P09'},       {'P05','P12'},                 '<= 5 detik (tiap pembaruan kWh)',       'SR-25'; ...
        'F3.3', {'P06'},       {'P05','P09','P12'},           'Kontinu 1 Hz & Sync NTP tiap 24 jam',   'SR-24, SR-40'; ...
        'F4.1', {'P12'},       {'P02','P05'},                 'Periodik 15 m + Instan Power-Loss ISR', 'SR-09, SR-11, SR-16a, SR-17, SR-42a, SR-44, SR-49'; ...
        'F4.2', {'P12'},       {'P05'},                       '60 +/- 2 s (FIFO 72h) & Batch <= 10 m', 'SR-06, SR-14, SR-15, SR-30, SR-45'; ...
        'F4.3', {'P11'},       {'P05','P06','P12'},           'On-demand (perintah / tenggang / sync)','SR-18, SR-37, SR-39, SR-45, SR-49'; ...
        'F4.4', {'P05'},       {'P12'},                       'Kontinu (WDT > 10 s -> pulih <= 5 s)',   'SR-16a, SR-47'; ...
        'F5.1', {'P14'},       {'P05','P07','P08','P09'},     'Auto-paging 5 +/- 0.5 detik',           'SR-04, SR-05, SR-20'; ...
        'F5.2', {'P14'},       {'P05','P07','P10','P12'},     'Event-driven / <= 5 detik',             'SR-10, SR-27, SR-41b, SR-42a'; ...
        'F6.1', {'P15','P16'}, {},                            'Kontinu 50 msg/m (puncak 360 msg/s)',   'SR-06, SR-16b, SR-23, SR-30, SR-45'; ...
        'F6.2', {'P19'},       {'P16'},                       '60 s / batch recovery & query <= 3 s',  'SR-16b, SR-23'; ...
        'F7.1', {'P17'},       {'P18','P19'},                 'On-demand & Bulanan Tgl 10 00:00 WIB',  'SR-26, SR-29a, SR-29b, SR-49'; ...
        'F7.2', {'P17'},       {'P16','P19'},                 'On-demand & Tick H+3 / 24j +/- 10 s',   'SR-07, SR-27, SR-42b'; ...
        'F7.3', {'P17','P16'}, {'P15'},                       'On-demand (ACK timeout > 10 s)',        'SR-07, SR-08, SR-18, SR-37, SR-38, SR-39, SR-41b, SR-49'; ...
        'F7.4', {'P18','P20'}, {'P19'},                       'On-demand (latensi <= 3 detik)',        'SR-23, SR-31, SR-32a, SR-32b, SR-39, SR-45, SR-49'; ...
        'F8.1', {'P13'},       {'P05','P07','P12'},           'On-demand (tombol 5s, <=10m, idle 15m)','SR-21, SR-44, SR-45, SR-46'; ...
        'F8.2', {'P14'},       {'P06','P07','P08','P10','P12'},'On-demand (tombol 2s <= 5s) & fault',  'SR-28, SR-40'; ...
        'F8.3', {'P13'},       {'P05','P12'},                 'On-demand / pemeliharaan (>= 3 tahun)', 'SR-43'; ...
        'F8.4', {'P11'},       {'P05','P12','P13'},           'On-demand (relokasi / disposisi)',      'SR-48' ...
    };

    for k = 1:size(alcTable, 1)
        fKey = alcTable{k,1};
        assert(isKey(funcMap, fKey), 'Kunci sub-fungsi tidak ditemukan di funcMap: %s', fKey);
        srcFunc = funcMap(fKey);
        rList   = alcTable{k,2};
        sList   = alcTable{k,3};
        freq    = alcTable{k,4};
        reqs    = alcTable{k,5};

        applyAllocList(scen, srcFunc, physMap, rList, 'R', freq, reqs);
        applyAllocList(scen, srcFunc, physMap, sList, 'S', freq, reqs);
    end

    aset.save();
end

function applyAllocList(scen, srcFunc, physMap, pList, roleChar, freq, reqs)
    for j = 1:numel(pList)
        pKey = pList{j};
        assert(isKey(physMap, pKey), 'Kunci komponen tidak ditemukan di physMap: %s', pKey);
        al = scen.allocate(srcFunc, physMap(pKey));
        al.applyStereotype('SPM_Profile.FunctionalAllocation');
        al.setProperty('SPM_Profile.FunctionalAllocation.Role', roleChar);
        al.setProperty('SPM_Profile.FunctionalAllocation.ExecutionFrequency', freq);
        al.setProperty('SPM_Profile.FunctionalAllocation.RequirementIDs', reqs);
    end
end

%% ========================================================================
%% 6. REQUIREMENTS SET & LINK SETS (SPM_Requirements.slreqx + .slmx)
%% ========================================================================
function buildRequirements(modelDir, funcMap, physMap)
    rs = slreq.new('SPM_Requirements.slreqx');
    cSN = rs.add('Id', 'GRP-SN', 'Summary', '12 Stakeholder Needs (SN-01..SN-09)',        'Type', 'Container');
    cOR = rs.add('Id', 'GRP-OR', 'Summary', '6 Operational Requirements (OR-01..OR-06)', 'Type', 'Container');
    cSR = rs.add('Id', 'GRP-SR', 'Summary', '54 System Requirements (SR-01..SR-49)',     'Type', 'Container');
    cTC = rs.add('Id', 'GRP-TC', 'Summary', '54 Test Cases (TC-01..TC-49)',              'Type', 'Container');

    reqMap = containers.Map();

    % 12 Stakeholder Needs
    snDefs = { ...
        'SN-01',  'Akurasi & Persistensi Energi Kamar (Pemilik Kos)',       'Pencatatan kWh riil akurat dan tahan gangguan daya/jaringan.'; ...
        'SN-02a', 'Pemantauan Terpusat 50 Kamar (Pemilik Kos)',            'Visibilitas konsumsi seluruh 50 kamar jarak jauh.'; ...
        'SN-02b', 'Pengaturan Tarif & Status Tagihan (Pemilik Kos)',       'Penetapan tarif dan pembaruan lunas/menunggak manual.'; ...
        'SN-03',  'Transparansi Konsumsi & Biaya (Penghuni Kos)',          'Informasi pemakaian dan estimasi biaya pribadi 24/7.'; ...
        'SN-04',  'Kontinuitas Pasokan Daya Listrik (Penghuni Kos)',       'Kepastian listrik menyala selama tidak menunggak/tenggang/luring.'; ...
        'SN-05a', 'Instalasi & Komisioning Lokal Cepat (Teknisi Lapangan)','Konfigurasi awal cepat di lokasi tanpa akses jarak jauh.'; ...
        'SN-05b', 'Diagnostik Gangguan Visual Lokal (Teknisi Lapangan)',   'Status kesehatan modul & kode kesalahan visual langsung.'; ...
        'SN-06',  'Kelayakan TCO 3 Tahun Hemat >= 30% (Pemilik Kos)',      'TCO 3 tahun <= Rp852.600,- vs pasang baru PLN Rp1.218.000,-.'; ...
        'SN-07a', 'Keselamatan Kelistrikan Fisik 220 VAC (Semua Pihak)',   'Isolasi dielektrik, surja, arus lebih, wadah UL94 V-0.'; ...
        'SN-07b', 'Keamanan Otoritas Kendali & Data (Pemilik Kos)',        'Proteksi keabsahan perintah, kredensial, dan privasi kamar.'; ...
        'SN-08',  'Pemisahan Konsumsi Pergantian Penghuni (Pemilik Kos)',  'Pembekuan indeks awal saat serah terima kamar tengah bulan.'; ...
        'SN-09',  'Kepatuhan Regulasi Kelistrikan & Perlindungan Penghuni (Regulasi)', 'Sub-metering cost-sharing hilir APP PLN & tenggang patut.' ...
    };
    for k = 1:size(snDefs, 1)
        r = cSN.add('Id', snDefs{k,1}, 'Summary', snDefs{k,2}, 'Description', snDefs{k,3}, 'Type', 'Functional');
        reqMap(snDefs{k,1}) = r;
    end

    % 6 Operational Requirements + Derive -> SN
    orDefs = { ...
        'OR-01', 'Akuisisi Parameter, Energi kWh, Waktu WIB & Indeks Awal', {'SN-01','SN-03','SN-08'}; ...
        'OR-02', 'Penyajian LCD Lokal & Antarmuka Subsistem Cloud RBAC',    {'SN-01','SN-02a','SN-03','SN-08'}; ...
        'OR-03', 'Kendali Daya Aman, Masa Tenggang 24h & Fail-Safe Luring', {'SN-02b','SN-04','SN-07b','SN-09'}; ...
        'OR-04', 'Komisioning Lokal, Firmware Aman & Diagnostik Visual',    {'SN-05a','SN-05b'}; ...
        'OR-05', 'Retensi NVM, Penyangga Luring 72h & Pemulihan WDT',       {'SN-01','SN-04'}; ...
        'OR-06', 'Kelayakan TCO 3 Tahun & Proteksi Keselamatan Fisik 220V', {'SN-06','SN-07a','SN-09'} ...
    };
    for k = 1:size(orDefs, 1)
        r = cOR.add('Id', orDefs{k,1}, 'Summary', orDefs{k,2}, 'Type', 'Functional');
        reqMap(orDefs{k,1}) = r;
        parents = orDefs{k,3};
        for j = 1:numel(parents)
            pKey = parents{j};
            assert(isKey(reqMap, pKey), 'Parent SN tidak ditemukan: %s', pKey);
            l = slreq.createLink(r, reqMap(pKey));
            l.Type = 'Derive';
        end
    end

    % 54 System Requirements + Parent OR + F#.# (Allocates) + P# (Implement) + TC Summary
    srSpecs = getSystemRequirementSpecs();
    anchorMap = readVerifyAnchors(fullfile(modelDir, 'verify_spm_model.m'));

    % Impor SPM_Profile.xml ke LinkSet SPM_Functional agar mendukung 'SPM_Profile.Allocates'
    lsFuncImported = false;

    for k = 1:size(srSpecs, 1)
        srId    = srSpecs{k,1};
        srSum   = srSpecs{k,2};
        srCat   = srSpecs{k,3};
        orList  = srSpecs{k,4};
        fList   = srSpecs{k,5};
        pList   = srSpecs{k,6};
        tcMeth  = srSpecs{k,7};
        tcSum   = srSpecs{k,8};

        rSR = cSR.add('Id', srId, 'Summary', srSum, 'Keywords', {srCat}, 'Type', 'Functional');
        reqMap(srId) = rSR;

        % 1) Derive: SR -> OR
        for j = 1:numel(orList)
            oKey = orList{j};
            assert(isKey(reqMap, oKey), 'Parent OR tidak ditemukan: %s', oKey);
            lDer = slreq.createLink(rSR, reqMap(oKey));
            lDer.Type = 'Derive';
        end

        % 2) Allocates: Sub-Fungsi F#.# (atau SYS-FUNC) -> SR
        for j = 1:numel(fList)
            fKey = fList{j};
            assert(isKey(funcMap, fKey), 'Fungsi alokasi tidak ditemukan: %s', fKey);
            lAlc = slreq.createLink(funcMap(fKey), rSR);
            if ~lsFuncImported
                lAlc.linkSet.importProfile('SPM_Profile.xml');
                lsFuncImported = true;
            end
            lAlc.Type = 'SPM_Profile.Allocates';
        end

        % 3) Implement: Komponen Fisik P# (atau SYS/S1/S2) -> SR
        for j = 1:numel(pList)
            pKey = pList{j};
            assert(isKey(physMap, pKey), 'Komponen implementasi tidak ditemukan: %s', pKey);
            lImp = slreq.createLink(physMap(pKey), rSR);
            lImp.Type = 'Implement';
        end

        % 4) Test Case TC# + Verify: TC# -> SR & verify_spm_model.m range -> TC#
        tcId = strrep(srId, 'SR-', 'TC-');
        rTC  = cTC.add('Id', tcId, 'Summary', tcSum, 'Keywords', {tcMeth}, 'Type', 'Informational');
        lVer1 = slreq.createLink(rTC, rSR);
        lVer1.Type = 'Verify';

        if isKey(anchorMap, tcId)
            ln = anchorMap(tcId);
            tr = slreq.createTextRange('verify_spm_model.m', [ln ln+1]);
            lVer2 = slreq.createLink(tr, rTC);
            lVer2.Type = 'Verify';
        else
            error('Jangkar baris uji untuk %s tidak ditemukan di verify_spm_model.m', tcId);
        end
    end

    slreq.saveAll();
end

function anchorMap = readVerifyAnchors(verifyFile)
    assert(isfile(verifyFile), 'Skrip verifikasi tidak ditemukan: %s', verifyFile);
    lines = readlines(verifyFile);
    anchorMap = containers.Map();
    for k = 1:numel(lines)
        tok = regexp(char(lines(k)), '^%%\s+(TC-\d+[ab]?)\s*$', 'tokens', 'once');
        if ~isempty(tok)
            anchorMap(tok{1}) = k;
        end
    end
end

%% ========================================================================
%% 7. EKSPOR GAMBAR RESOLUSI TINGGI (PNG 300 DPI)
%% ========================================================================
function exportAllDiagrams(modelDir, mf, mp)
    expDir = fullfile(modelDir, 'exports');
    if ~exist(expDir, 'dir'), mkdir(expDir); end
    targets = { ...
        'SPM_Functional',                                                   '01_SPM_Functional_Context_Root.png'; ...
        'SPM_Functional/SYS_FunctionalArchitecture',                        '02_SPM_Functional_F1_to_F8.png'; ...
        'SPM_Physical',                                                     '03_SPM_Physical_Context_Root.png'; ...
        'SPM_Physical/SYS_SmartPowerSystem',                                '04_SPM_Physical_System_Hierarchy.png'; ...
        'SPM_Physical/SYS_SmartPowerSystem/S1_UnitKamarEdge',               '05_SPM_Physical_S1_UnitKamarEdge.png'; ...
        'SPM_Physical/SYS_SmartPowerSystem/S2_SubsistemCloud',              '06_SPM_Physical_S2_SubsistemCloud.png'; ...
        'SPM_Physical/SYS_SmartPowerSystem/S1_UnitKamarEdge/P02_IsolatedSMPSPowerLoss', '07_SPM_Physical_P02_SMPS_PowerLoss.png'; ...
        'SPM_Physical/SYS_SmartPowerSystem/S1_UnitKamarEdge/P05_MCUPlatformESP32S3',    '08_SPM_Physical_P05_ESP32S3_Internals.png' ...
    };
    for k = 1:size(targets, 1)
        sysPath = targets{k,1};
        outPng  = fullfile(expDir, targets{k,2});
        try
            Simulink.BlockDiagram.arrangeSystem(sysPath);
        catch
        end
        print(['-s' sysPath], '-dpng', '-r300', outPng);
    end
    mf.save();
    mp.save();

    % Ekstrak snapshot seluruh 5 Architecture Views via Simulink Report Generator
    tmpRptDir = fullfile(tempdir, 'spm_view_snapshots');
    if exist(tmpRptDir, 'dir'), rmdir(tmpRptDir, 's'); end
    mkdir(tmpRptDir);
    try
        exportViewsViaRptgen(mf, 'SPM_Functional', expDir, tmpRptDir);
        exportViewsViaRptgen(mp, 'SPM_Physical',   expDir, tmpRptDir);
    catch ME
        try, rmdir(tmpRptDir, 's'); catch, end
        error('Ekspor Architecture View gagal: %s', ME.message);
    end
    try, rmdir(tmpRptDir, 's'); catch, end

    expectedViews = { ...
        'View_V1_Functional_4_Swimlane.svg', ...
        'View_V2_Physical_System_Hierarchy.svg', ...
        'View_V3_HV_LV_Galvanic_Isolation.svg', ...
        'View_V4_Spotlight_Cutoff_ClosedLoop.svg', ...
        'View_V5_SPOF_Critical_Components.svg' ...
    };
    for k = 1:numel(expectedViews)
        svgFile = fullfile(expDir, expectedViews{k});
        assert(isfile(svgFile), 'Berkas SVG View tidak terbentuk setelah ekspor: %s', svgFile);
    end
end

function closeModelSessions()
    try, slreq.clear(); catch, end
    try, systemcomposer.allocation.AllocationSet.closeAll(); catch, end
    try, bdclose('all'); catch, end
    try, Simulink.data.dictionary.closeAll('-discard'); catch, end
    try, systemcomposer.profile.Profile.closeAll(); catch, end
end

function exportViewsViaRptgen(mObj, modelName, expDir, tmpRptDir)
    vs = mObj.Views;
    for k = 1:numel(vs)
        vs(k).runQuery();
    end
    vf = systemcomposer.rptgen.finder.ViewFinder(modelName);
    vr = find(vf);
    if isempty(vr), return; end
    for k = 1:numel(vr)
        snap = vr(k).Snapshot;
        if isempty(snap), continue; end
        safeName = regexprep(char(vr(k).Name), '[^A-Za-z0-9_]', '_');
        rptBase  = fullfile(tmpRptDir, safeName);
        rpt = slreportgen.report.Report(rptBase, 'html');
        append(rpt, snap);
        close(rpt);
        copied = false;
        try
            imgSrc = snap.Image;
            if ~isempty(imgSrc) && isfile(imgSrc)
                [~,~,ext] = fileparts(imgSrc);
                copyfile(imgSrc, fullfile(expDir, ['View_' safeName ext]), 'f');
                copied = true;
            end
        catch
        end
        if ~copied
            foundImgs = [dir(fullfile(tmpRptDir, safeName, '**', '*.svg')); ...
                         dir(fullfile(tmpRptDir, safeName, '**', '*.png'))];
            if isempty(foundImgs) && isfile([rptBase '.htmx'])
                unzipDir = fullfile(tmpRptDir, [safeName '_unzipped']);
                unzip([rptBase '.htmx'], unzipDir);
                foundImgs = [dir(fullfile(unzipDir, '**', '*.svg')); ...
                             dir(fullfile(unzipDir, '**', '*.png'))];
            end
            if ~isempty(foundImgs)
                [~, idxMax] = max([foundImgs.bytes]);
                imgSrc = fullfile(foundImgs(idxMax).folder, foundImgs(idxMax).name);
                [~,~,ext] = fileparts(imgSrc);
                copyfile(imgSrc, fullfile(expDir, ['View_' safeName ext]), 'f');
            end
        end
    end
end

%% ========================================================================
%% HELPER KONEKSI, ENTITAS EKSTERNAL & TABEL MASTER 54 SR
%% ========================================================================
function connectComponents(srcComp, srcPortName, srcType, dstComp, dstPortName, dstType, iface)
    ensurePort(srcComp.Architecture, srcPortName, srcType, iface);
    ensurePort(dstComp.Architecture, dstPortName, dstType, iface);
    connect(srcComp.getPort(srcPortName), dstComp.getPort(dstPortName));
end

function delegateIn(parentComp, parentPortName, parentType, childComp, childPortName, childType, iface)
    ensurePort(parentComp.Architecture, parentPortName, parentType, iface);
    ensurePort(childComp.Architecture,  childPortName,  childType,  iface);
    connect(parentComp.Architecture.getPort(parentPortName), childComp.getPort(childPortName));
end

function delegateOut(childComp, childPortName, childType, parentComp, parentPortName, parentType, iface)
    ensurePort(childComp.Architecture,  childPortName,  childType,  iface);
    ensurePort(parentComp.Architecture, parentPortName, parentType, iface);
    connect(childComp.getPort(childPortName), parentComp.Architecture.getPort(parentPortName));
end

function ensurePort(archObj, portName, portType, iface)
    p = archObj.getPort(portName);
    if isempty(p)
        archObj.addPort(portName, portType);
        p = archObj.getPort(portName);
    end
    if ~isempty(iface)
        p.setInterface(iface);
    end
end

function s = boolStr(tf)
    if tf, s = 'true'; else, s = 'false'; end
end

function applyExtProps(comp, s)
    st = 'SPM_Profile.ExternalEntity';
    comp.applyStereotype(st);
    comp.setProperty([st '.ElementID'],          s.ID);
    comp.setProperty([st '.ComponentCategory'],  'SPM_CategoryEnum.ExternalEntity');
    comp.setProperty([st '.SubsystemID'],        'SPM_SubsystemEnum.EXT');
    comp.setProperty([st '.IsPrimaryComponent'], 'false');
    comp.setProperty([st '.COTS_TRL'],           num2str(s.COTS_TRL));
    comp.setProperty([st '.Integration_TRL'],    num2str(s.Int_TRL));
    comp.setProperty([st '.IsSPOF'],             boolStr(s.IsSPOF));
    comp.setProperty([st '.VoltageZone'],        s.VoltageZone);
    comp.setProperty([st '.InHVIsolationView'],  boolStr(s.InHVIsolationView));
end

function specs = getExternalEntitySpecs()
    specs = [ ...
        struct('ID','EXT-01','BlockName','EXT01_PemilikKos',            'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.External_Zone','InHVIsolationView',false), ...
        struct('ID','EXT-02','BlockName','EXT02_PenghuniKos',           'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.External_Zone','InHVIsolationView',false), ...
        struct('ID','EXT-03','BlockName','EXT03_TeknisiLapangan',       'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.External_Zone','InHVIsolationView',false), ...
        struct('ID','EXT-04','BlockName','EXT04_JalurListrikPLN',       'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.HV_220VAC',    'InHVIsolationView',true),  ...
        struct('ID','EXT-05','BlockName','EXT05_BebanListrikKamar',     'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.HV_220VAC',    'InHVIsolationView',true),  ...
        struct('ID','EXT-06','BlockName','EXT06_ServerNTPPublik',       'COTS_TRL',9,'Int_TRL',9,'IsSPOF',false,'VoltageZone','SPM_VoltageZoneEnum.External_Zone','InHVIsolationView',false), ...
        struct('ID','EXT-07','BlockName','EXT07_JaringanWiFiISPGedung', 'COTS_TRL',9,'Int_TRL',5,'IsSPOF',true, 'VoltageZone','SPM_VoltageZoneEnum.External_Zone','InHVIsolationView',false)  ...
    ];
end

function specs = getSystemRequirementSpecs()
    specs = { ...
      'SR-01',  'Ukur V/I/W/f (BL0942) + cos phi (firmware P08/P09) <= 5s & anti-creep < 3.0 W','Functional',{'OR-01'},{'F1.1','F1.2'},                {'P03','P08'},               'Test',              'Uji 100 siklus akuisisi <= 5s, f = 50 +/- 1 Hz, & anti-creep < 3.0 W = 0 W'; ...
      'SR-02',  'Akumulasi energi listrik aktif kamar (kWh)',               'Functional',     {'OR-01'},         {'F3.1'},                       {'P09'},                     'Test',              'Validasi integrasi energi kWh presisi <= +/-0.01 kWh (<= 0.1%)'; ...
      'SR-03',  'Reset Siklus Penagihan Bulanan tgl 10 00:00 WIB & catch-up','Functional',    {'OR-01'},         {'F3.1'},                       {'P09'},                     'Demonstration',     'Uji rollover tgl 10 online, luring 48h, & blackout 23:50-00:10'; ...
      'SR-04',  'Tampilkan V, I, W, cos phi, kWh & biaya di LCD lokal',     'Functional',     {'OR-02'},         {'F5.1'},                       {'P07','P14'},               'Inspection',        'Inspeksi kelengkapan 6 parameter di layar LCD 1602'; ...
      'SR-05',  'Auto-paging display LCD otomatis setiap 5 +/- 0.5 detik',  'Functional',     {'OR-02'},         {'F5.1'},                       {'P07','P14'},               'Demonstration',     'Pengukuran jeda auto-paging 20 siklus berurutan'; ...
      'SR-06',  'Kirim paket telemetri tiap 60 +/- 2 detik saat daring',    'Functional',     {'OR-02'},         {'F4.2','F6.1'},                {'P12','P15','P16'},         'Test',              'Pantau >= 98% dari 1.440 paket telemetri dalam 24 jam'; ...
      'SR-07',  'Validasi ubah status tagihan & sinyal kendali resmi',      'Functional',     {'OR-03'},         {'F7.2','F7.3'},                {'P16','P17'},               'Demonstration',     'Uji 30x perubahan status lunas/menunggak di dasbor'; ...
      'SR-08',  'Pemutusan pasca-24h, cek closed-loop <= 0.05 A & pantau latar OFF ERR-RELAY-WELD','Functional',{'OR-03'},{'F2.1','F2.2','F7.3'},{'P04','P10','P16','P17'}, 'Test',              'Timer 24h +/- 10s, arus <= 0.05 A, & injeksi welded contact > 0.05 A <= 3s/5s'; ...
      'SR-09',  'Sambung kembali status lunas & pulih status relai NVM',    'Functional',     {'OR-03'},         {'F2.1','F4.1'},                {'P04','P12'},               'Demonstration',     '20x uji pulih relai dari NVM pasca-padam PLN tanpa internet'; ...
      'SR-10',  'Indikator status koneksi & kondisi perangkat di LCD',      'Functional',     {'OR-04'},         {'F5.2'},                       {'P07','P14'},               'Inspection',        'Amati kesesuaian ikon jaringan/status 20 pengamatan'; ...
      'SR-11',  'Simpan kWh tiap 15 m & power-loss interrupt 0 kWh hilang', 'Functional',     {'OR-05'},         {'F4.1'},                       {'P02','P12'},               'Demonstration',     '10x cabut paksa AC 220V dengan kehilangan tepat 0 kWh'; ...
      'SR-12',  'Aktuasi buka/tutup kontak relai tervalidasi <= 2.0 detik', 'Non-Functional', {'OR-03'},         {'F2.1'},                       {'P04'},                     'Test',              '30/30 uji osiloskop aktuasi relai <= 2.0 detik'; ...
      'SR-13',  'Galat energi <= 2.0% dan faktor daya cos phi <= 0.02',     'Non-Functional', {'OR-01'},         {'F1.1'},                       {'P03'},                     'Test',              'Kalibrator Profil A (resistif), Profil B (cos phi 0.5-0.8), & Profil C'; ...
      'SR-14',  'Buffer sirkular FIFO luring minimal 72 jam (4.320 data)',  'Non-Functional', {'OR-05'},         {'F4.2'},                       {'P05','P12'},               'Test',              'Putus internet 72 jam + cek jam ke-73 tanpa korup kWh'; ...
      'SR-15',  'Unggah batch antrean luring staggered jitter <= 10 menit', 'Non-Functional', {'OR-05'},         {'F4.2'},                       {'P12'},                     'Test',              'Simulasi 50 kamar pulih serentak pasca-72h <= 10 menit'; ...
      'SR-16a', 'Ketersediaan lokal Unit Kamar Edge >= 99.5% independen net','Non-Functional',{'OR-01','OR-05'}, {'F4.1','F4.4'},                {'P05','P12'},               'Analysis',          'Audit log ketersediaan lokal 30 hari >= 99.5%'; ...
      'SR-16b', 'Ketersediaan layanan Subsistem Cloud >= 99.0% per bulan',  'Non-Functional', {'OR-02'},         {'F6.1','F6.2'},                {'P15','P16','P19'},         'Analysis',          'Audit log Subsistem Cloud 30 hari >= 99.0%'; ...
      'SR-17',  'Retensi parameter & kWh di NVM tanpa korupsi saat padam',  'Non-Functional', {'OR-05'},         {'F4.1'},                       {'P12'},                     'Demonstration',     '20 siklus padam-nyala PLN identik 100% di NVM'; ...
      'SR-18',  'Validasi HMAC-SHA256 unik, Device ID, ts <= 60s (atau time-resync), & nonce','Non-Functional',{'OR-03'},{'F4.3','F7.3'},         {'P05','P11','P16','P17'},   'Test',              '30 paket cacat/replay ditolak 100% & time-resync saat TIME_VALID=FALSE'; ...
      'SR-19',  'Isolasi dielektrik tegangan tinggi >= 2.000 VAC 60 detik', 'Non-Functional', {'OR-06'},         {'F1.3'},                       {'P01','P02','P03','P04'},   'Inspection + Test', 'Uji hipot tester 2.000 VAC 60 s (I_bocor < 1.0 mA)'; ...
      'SR-20',  'Layar LCD backlight tinggi karakter >= 5.0 mm jarak >=1.5m','Non-Functional',{'OR-02'},         {'F5.1'},                       {'P07','P14'},               'Demonstration',     'Uji baca jarak 1.5 m oleh 10 responden'; ...
      'SR-21',  'Mode Komisioning Lokal SoftAP WPA2/3 SmartPower-<MAC4>/<RoomID> <= 4 langkah <= 10 m','Interface',{'OR-04'},{'F8.1'},             {'P05','P13'},               'Demonstration + Test','5 uji komisioning <= 10 menit (passphrase dalam segel) & idle 15 m'; ...
      'SR-22',  'TCO 3 tahun <= Rp852.600/kamar (hemat >= 30% vs PLN)',     'Constraint',     {'OR-06'},         {'SYS-FUNC'},                   {'SYS','S1','S2'},           'Analysis',          'Audit TCO 3 tahun K1 = Rp736.053 <= Rp852.600'; ...
      'SR-23',  'Kapasitas 50 kamar simultan dengan latensi UI <= 3 detik', 'Non-Functional', {'OR-02'},         {'F6.1','F6.2','F7.4'},         {'P15','P16','P18','P19','P20'},'Test',           'Generator beban 50 unit simultan & latensi UI <= 3 s'; ...
      'SR-24',  'RTC berdaya cadangan (< 2.0 s/hari) & sync NTP tiap 24 j', 'Functional',     {'OR-01'},         {'F3.3'},                       {'P06','P09'},               'Demonstration',     'Uji deviasi RTC luring 48 jam < 2.0 s/hari & sync NTP'; ...
      'SR-25',  'Kalkulasi biaya lokal Round Half Up ke Rupiah bulat',      'Functional',     {'OR-01'},         {'F3.2'},                       {'P09'},                     'Test',              'Uji nilai pecahan tepi x.49 / x.50 cocok LCD vs Cloud'; ...
      'SR-26',  'Ubah tarif berperingatan plafon PLN & efektif Tgl 10',      'Functional',     {'OR-02'},         {'F7.1'},                       {'P17'},                     'Demonstration',     'Input tarif di atas R-1 PLN & verifikasi aktif tgl 10'; ...
      'SR-27',  'Pengingat H+3 & hitung mundur Masa Tenggang 24 jam',       'Functional',     {'OR-02','OR-03'}, {'F5.2','F7.2'},                {'P14','P17'},               'Demonstration',     '10 simulasi H+3 & hitung mundur konsisten LCD/Dasbor'; ...
      'SR-28',  'Tombol diagnostik 2 s, switched ADC V_bat + OSF, & ERR-* <= 5 s','Functional',{'OR-04'},        {'F8.2'},                       {'P07','P14'},               'Demonstration',     'Injeksi gangguan sensor/Wi-Fi/CR2032 < 2.5V (switched ADC) & tombol 2s <= 5 s'; ...
      'SR-29a', 'Mode Kamar Kosong baku OFF & pos pemeliharaan Pemilik Kos','Functional',     {'OR-03'},         {'F2.1','F7.1'},                {'P04','P17'},               'Demonstration',     'Aktifkan Mode Kamar Kosong & cek akumulasi pos Pemilik Kos'; ...
      'SR-29b', 'Bekukan Indeks Awal Penghuni check-in tengah bulan & reset tgl 10','Functional',{'OR-01'},     {'F7.1'},                       {'P17'},                     'Demonstration',     'Check-in tgl 22 prorata tanpa ganggu tgl 10 & reset indeks saat tutup tgl 10'; ...
      'SR-30',  'Komunikasi MQTT TLS Port 8883 QoS 1, Keepalive <= 60s, LWT','Interface',     {'OR-02','OR-03'}, {'F4.2','F6.1'},                {'P12','P15','P16'},         'Test',              'Packet capture TLS 8883, QoS 1, LWT & payload JSON valid'; ...
      'SR-31',  'Antarmuka Web RBAC Pemilik 50 kamar vs Penghuni read-only','Interface',      {'OR-02'},         {'F7.4'},                       {'P18','P20'},               'Demonstration',     'Uji hak akses Pemilik Kos vs Penghuni Kos pada dasbor'; ...
      'SR-32a', 'Autentikasi JWT <=12j/7h, kunci 15 m (5x/15m per RoomID), & cabut sesi <= 5s','Non-Functional',{'OR-02','OR-03'},{'F7.4'},       {'P18','P20'},               'Test',              'Uji kunci 15 m (5x gagal), expiry JWT & pencabutan sesi <= 5 s'; ...
      'SR-32b', 'Enkripsi web HTTPS TLS 1.3 & tolak lintas kamar HTTP 403', 'Non-Functional', {'OR-02','OR-03'}, {'F7.4'},                       {'P18','P20'},               'Test',              'Uji akses API kamar lain mengembalikan HTTP 403 Forbidden'; ...
      'SR-33',  'UART 9600 bps 8-N-1 23-byte + 8-bit inverted checksum ~(Sum & 0xFF)','Interface',{'OR-01'},     {'F1.2'},                       {'P03','P08'},               'Test',              'Injeksi bit korup UART 23-byte ditolak 100% via 8-bit inverted checksum tanpa ubah kWh'; ...
      'SR-34',  'Creepage/clearance PCB >= 6.0 mm, opto >= 2.5 kVAC, level shifter I2C','Constraint',{'OR-06'},  {'F1.3'},                       {'P01','P02','P03','P04'},   'Inspection',        'Inspeksi mikroskop >= 6.0 mm & verifikasi datasheet isolasi + proteksi I2C'; ...
      'SR-35',  'Ketahanan suhu/RH & wadah IP51 termoplastik UL94 V-0',     'Constraint',     {'OR-06'},         {'F1.3'},                       {'P01'},                     'Test + Inspection', 'Uji siklus suhu -10..+60 C, operasi 0..+50 C & IP51/UL94 V-0'; ...
      'SR-36',  'MOV 14D431K >= 275 VAC / 4.5 kA & sekering cepat 16 A di jalur fasa','Constraint',{'OR-06'},   {'F1.3'},                       {'P01'},                     'Test + Inspection', 'Injeksi surja IEC 61000-4-5 (2 kV / 1 kA) MOV & simulasi hubung singkat sekering 16 A'; ...
      'SR-37',  'Idempotensi ring-buffer 64-128 Command UUID di NVM (0 aktuasi ulang relai)','Functional',{'OR-03'},{'F4.3','F7.3'},            {'P11','P16','P17'},         'Test',              'Kirim 5x perintah UUID sama: 1x aktuasi & 4x balas ACK + ring-buffer 64-128 UUID'; ...
      'SR-38',  'ACK timeout > 10 s & rekonsiliasi status otomatis',        'Functional',     {'OR-02','OR-03'}, {'F7.3'},                       {'P16','P17'},               'Test',              'Blokir ACK > 10 s & verifikasi rekonsiliasi anti split-brain'; ...
      'SR-39',  'Kontinuitas Daya Fail-Safe saat luring & peringatan anomali > 2 jam atau >= 3x LWT/60m (<= 10s)','Non-Functional',{'OR-03'},{'F4.3','F7.3','F7.4'},{'P11','P16','P17','P18','P20'},'Test','Putus Wi-Fi melewati 24h: tetap ON; P16/P20 kirim alert > 2j atau >= 3x LWT/60m <= 10 s'; ...
      'SR-40',  'Fallback waktu via MQTT 8883/TLS pasca 3x timeout NTP >=15s','Functional',   {'OR-01','OR-04'}, {'F3.3','F8.2'},                {'P06','P09','P14'},         'Test',              'Blokir UDP 123: uji fallback & tampil ERR-04-TIME'; ...
      'SR-41a', 'Trip otonom > 10.0 A > 3.0 s + auto-reclose 30 s',         'Functional',     {'OR-03','OR-06'}, {'F2.3'},                       {'P10'},                     'Test',              'Uji beban > 10 A > 3 s trip & auto-reclose jaga tenggang'; ...
      'SR-41b', 'Overload Lockout 3x/5m, LCD DAYA TRIP, & reset autentikasi','Functional',    {'OR-03','OR-06'}, {'F2.3','F5.2','F7.3'},         {'P10','P14','P16','P17'},   'Test',              'Picu 3x trip dalam 5 m: lockout & pulih hanya pasca-reset'; ...
      'SR-42a', 'Pulih mandiri sisa Masa Tenggang dari NVM pasca-blackout', 'Functional',     {'OR-05'},         {'F4.1','F5.2'},                {'P12','P14'},               'Demonstration',     'Padam PLN 30 m saat tenggang & cek pulih mandiri tanpa net'; ...
      'SR-42b', 'Kompensasi tenggat proporsional bila PLN tingkat gedung (>= 50% unit) padam >= 1 jam','Functional',{'OR-03'},{'F7.2'},         {'P17'},                     'Demonstration',     'Simulasi padam gedung >= 50% unit 2 jam memundurkan tenggat +2 jam (padam tunggal tercatat anomali)'; ...
      'SR-43',  'Verifikasi tanda tangan OTA (>= 3 thn) & auto-rollback',   'Functional',     {'OR-03','OR-04'}, {'F8.3'},                       {'P05','P13'},               'Test + Inspection', 'Tolak OTA palsu 100%, inspeksi dukungan >= 3 thn, & automatic rollback gagal boot'; ...
      'SR-44',  'Simpan kunci operasional di NVS AES-XTS (eFuse KEK), 0 kunci universal, debug off','Non-Functional',{'OR-03'},{'F4.1','F8.1'},  {'P05','P12','P13'},         'Inspection + Test', 'Inspeksi dump Flash terenkripsi AES-XTS (eFuse KEK) & JTAG/SWD nonaktif'; ...
      'SR-45',  'Validasi ketat tipe/panjang/rentang JSON MQTT, portal & API','Non-Functional',{'OR-02','OR-03'},{'F4.2','F4.3','F6.1','F7.4','F8.1'},{'P11','P12','P13','P15','P16','P18','P20'},'Test',              'Kirim payload JSON/portal/API cacat ditolak aman tanpa crash'; ...
      'SR-46',  'Proteksi fisik tombol komisioning & terminal 220 VAC',     'Constraint',     {'OR-03','OR-06'}, {'F1.3','F8.1'},                {'P01','P07','P13'},         'Inspection',        'Inspeksi mekanis wadah bersegel & lubang pin tersembunyi'; ...
      'SR-47',  'Hardware Watchdog reset > 10 s & pulih status NVM <= 5 s', 'Non-Functional', {'OR-05'},         {'F4.4'},                       {'P05','P12'},               'Test',              'Injeksi hang/deadlock task: WDT reset <= 10 s & pulih <= 5 s'; ...
      'SR-48',  'Secure factory wipe zeroize kredensial & kunci operasional NVS P05.2 + cabut ID P19','Functional',{'OR-03','OR-04'},{'F8.4'},   {'P11'},                     'Demonstration',     'Eksekusi factory wipe & inspeksi NVS bersih 100% + cabut Device ID di P19'; ...
      'SR-49',  'Hot-swap unit cadangan SPARE ber-HMAC NVS unik (toleransi total <= 60s/luring), default luring ON + proteksi lokal, & re-bind SPARE Pemilik Kos ber-HMAC/UUID + billing_cycle_id tanpa rusak Indeks Awal & Tgl 10','Functional',{'OR-01','OR-03','OR-04'},{'F1.3','F3.1','F4.1','F4.3','F7.1','F7.3','F7.4'},{'P01','P09','P11','P12','P16','P17','P18','P19','P20'},'Demonstration + Test','Hot-swap cold spare lemari terkunci (kunci HMAC NVS unik SPARE): default luring ON/0.00 kWh, re-bind RBAC SPARE + audit P19, & daring sync carry_over_kwh + billing_cycle_id cocok 100% LCD vs Cloud' ...
    };
end
