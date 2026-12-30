#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Wav

cat << EOF

    // the attack horn (watch-attacks.sh's Horn), made here rather than
    // loaded: Wav is a WAV file's bytes, 16-bit mono at 22050 Hz. Two horn
    // blasts, a low one and a higher one, each a fundamental with its
    // overtones (a brassy sound), swelling in, held with a slight waver,
    // and fading out.
    let ${v}rate = 22050u32;
    let ${v}notes: [(f32, f32, f32); 2] = [(0.0, 0.45, 196.0), (0.5, 1.05, 261.6)];
    let ${v}length = (${v}rate as f32 * 1.1) as usize;
    let mut ${v}samples: Vec<i16> = Vec::with_capacity(${v}length);
    for ${v}n in 0..${v}length {
        let ${v}t = ${v}n as f32 / ${v}rate as f32;
        let mut ${v}value = 0.0f32;
        for (${v}from, ${v}to, ${v}pitch) in ${v}notes {
            if ${v}t >= ${v}from && ${v}t < ${v}to {
                let ${v}age = ${v}t - ${v}from;
                let ${v}left = ${v}to - ${v}t;
                let ${v}swell = (${v}age / 0.06).min(1.0) * (${v}left / 0.12).min(1.0);
                let ${v}phase = std::f32::consts::TAU * ${v}pitch * (${v}age + 0.002 * (std::f32::consts::TAU * 5.0 * ${v}age).sin());
                let ${v}tone = ${v}phase.sin() + 0.6 * (2.0 * ${v}phase).sin() + 0.35 * (3.0 * ${v}phase).sin() + 0.2 * (4.0 * ${v}phase).sin();
                ${v}value += ${v}swell * ${v}tone / 2.15;
            }
        }
        ${v}samples.push((${v}value * 0.7 * i16::MAX as f32) as i16);
    }
    let ${v}data = (${v}samples.len() * 2) as u32;
    let mut ${v}bytes: Vec<u8> = Vec::with_capacity(44 + ${v}data as usize);
    ${v}bytes.extend_from_slice(b"RIFF");
    ${v}bytes.extend_from_slice(&(36 + ${v}data).to_le_bytes());
    ${v}bytes.extend_from_slice(b"WAVEfmt ");
    ${v}bytes.extend_from_slice(&16u32.to_le_bytes());
    ${v}bytes.extend_from_slice(&1u16.to_le_bytes()); // PCM
    ${v}bytes.extend_from_slice(&1u16.to_le_bytes()); // mono
    ${v}bytes.extend_from_slice(&${v}rate.to_le_bytes());
    ${v}bytes.extend_from_slice(&(${v}rate * 2).to_le_bytes()); // bytes a second
    ${v}bytes.extend_from_slice(&2u16.to_le_bytes()); // bytes a sample
    ${v}bytes.extend_from_slice(&16u16.to_le_bytes()); // bits a sample
    ${v}bytes.extend_from_slice(b"data");
    ${v}bytes.extend_from_slice(&${v}data.to_le_bytes());
    for ${v}sample in ${v}samples.iter() {
        ${v}bytes.extend_from_slice(&${v}sample.to_le_bytes());
    }
    ${!wav} = ${v}bytes;

EOF
