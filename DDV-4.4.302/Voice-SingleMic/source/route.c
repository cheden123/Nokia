    /* DDV cellular trial. Keep the selected output and use its paired
     * single-mic ACDB input. Leave VoIP, headsets and HFP unchanged. */
    if (mode == AUDIO_MODE_IN_CALL &&
        ((out_device == AUDIO_DEVICE_OUT_EARPIECE &&
          snd_device == SND_DEVICE_IN_VOICE_DMIC) ||
         ((out_device == AUDIO_DEVICE_OUT_SPEAKER ||
           out_device == AUDIO_DEVICE_OUT_SPEAKER_SAFE) &&
          snd_device == SND_DEVICE_IN_VOICE_SPEAKER_DMIC)) &&
        !audio_extn_hfp_is_active(adev)) {
        char product[PROPERTY_VALUE_MAX];
        property_get("ro.product.vendor.device", product, "");
        if (!strcmp(product, "DDV")) {
            snd_device = (out_device == AUDIO_DEVICE_OUT_EARPIECE) ?
                         SND_DEVICE_IN_HANDSET_MIC : SND_DEVICE_IN_VOICE_SPEAKER_MIC;
            adev->acdb_settings &= ~DMIC_FLAG;
            ALOGI("DDV cellular single mic: %s", device_table[snd_device]);
        }
    }
