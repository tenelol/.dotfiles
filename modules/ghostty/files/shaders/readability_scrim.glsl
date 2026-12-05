// Darkens the background behind the text so it reads on a see-through window.
// modules/ghostty swaps in myconfig.theme.ghostty.readabilityScrim, and
// wallpaper-theme.py one that suits the wallpaper; keep this line as it is.
const float SCRIM_ALPHA = 0.42;
// The scrim color is the background scaled by this; wallpaper-theme.py swaps in
// black on Linux.
const float SCRIM_SHADE = 0.55;

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 baseColor = texture(iChannel0, uv);

    if (SCRIM_ALPHA <= 0.0) {
        fragColor = baseColor;
        return;
    }

    float backgroundMask = 1.0 - smoothstep(0.02, 0.18, baseColor.a);
    float scrimAlpha = SCRIM_ALPHA * backgroundMask;
    // wallpaper-theme.py assumes this color when it picks the alpha.
    vec3 scrimColor = iBackgroundColor * SCRIM_SHADE;
    vec3 color = mix(baseColor.rgb, scrimColor, scrimAlpha);

    fragColor = vec4(color, max(baseColor.a, scrimAlpha));
}
