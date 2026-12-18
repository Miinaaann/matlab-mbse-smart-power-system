classdef SPM_CategoryEnum < Simulink.IntEnumType
    % SPM_CATEGORYENUM Enumerasi kategori komponen fisik & entitas eksternal (SPM_Physical.slx).
    enumeration
        System(1)
        Subsystem(2)
        Hardware(3)
        Sensor(4)
        Actuator(5)
        EmbeddedSoftware(6)
        CloudService(7)
        Subcomponent(8)
        ExternalEntity(9)
    end
end
