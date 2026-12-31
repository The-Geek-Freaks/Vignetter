--[[
  Vignetter for OBS Studio
  Vignette filter with four shapes, colour blend modes and 16 presets.

  Author:  TheGeekFreaks
  Version: 3.0.0
  Source:  https://github.com/The-Geek-Freaks/Vignetter
]]

local obs = obslua
local bit = require("bit")

local VERSION = "3.0.0"

local function log_info(msg)  obs.blog(obs.LOG_INFO,    "[Vignetter] " .. tostring(msg)) end
local function log_warn(msg)  obs.blog(obs.LOG_WARNING, "[Vignetter] " .. tostring(msg)) end
local function log_error(msg) obs.blog(obs.LOG_ERROR,   "[Vignetter] " .. tostring(msg)) end

-- ---------------------------------------------------------------------------
-- Translations
-- ---------------------------------------------------------------------------
local L10N = {
    ["en-US"] = {
        filter_name = "Vignetter",
        presets = "Preset",
        presets_desc = "Choosing a preset applies it once. The position of the vignette is kept. Change any slider afterwards; your changes stay until you choose another preset.",
        preset_custom = "Custom",
        apply_preset = "Apply preset again",
        inner_radius = "Inner Radius",
        inner_radius_desc = "Where the vignette starts. Everything inside this radius stays untouched.",
        outer_radius = "Outer Radius",
        outer_radius_desc = "Where the vignette reaches full strength. A larger distance to the inner radius gives a softer falloff.",
        opacity = "Opacity",
        opacity_desc = "Strength of the vignette.",
        position = "Position",
        center_x = "Center X",
        center_y = "Center Y",
        form = "Shape",
        shape_type = "Shape Type",
        shape_oval = "Oval",
        shape_rectangle = "Rectangle",
        shape_diamond = "Diamond",
        shape_star = "Star",
        shape_strength = "Shape Strength",
        shape_strength_desc = "Scales the rectangle, diamond and star shape. Higher values move the vignette inwards.",
        rotation = "Rotation",
        aspect_ratio = "Aspect Ratio",
        aspect_ratio_desc = "Above 1 the vignette gets narrower, below 1 wider.",
        use_color = "Custom Color",
        vignette_color = "Vignette Color",
        blend_mode = "Blend Mode",
        blend_normal = "Normal",
        blend_multiply = "Multiply",
        blend_screen = "Screen",
        blend_overlay = "Overlay",
        classic = "Classic darkening (Vignetter 2.0)",
        classic_desc = "Renders the dark vignette like version 2.0: the middle of the image gets brighter, the top and bottom rows darker, and the edges become see-through. Ticked automatically for filters that were adjusted in 2.0, so they keep their look. Only used while Custom Color is off.",
        info = "Vignetter %s · inside the inner radius the image is untouched, at the outer radius the vignette is at full strength.",
        description = "Vignette filter with four shapes, colour blend modes and %d presets.",
        how_to = "Add it via <i>Filters &rarr; + &rarr; %s</i> on any source or scene.",
        -- presets
        cinematic = "Cinematic Look", sepia = "Sepia Tone", oval = "Oval Vignette", dramatic = "Dramatic Contrast",
        vintage = "Vintage Look", horror = "Horror/Mystery", dream = "Dream Sequence", focus = "Focus Vignette",
        glowing = "Glowing Borders", cyberpunk = "Cyberpunk", split = "Split-Toning", retro = "Retro Gaming",
        oldfilm = "Old Film", sunset = "Sunset", duotone = "Duotone", neon = "Neon Lights",
    },
    ["de-DE"] = {
        filter_name = "Vignetter",
        presets = "Voreinstellung",
        presets_desc = "Eine Voreinstellung wird beim Auswählen einmal angewendet. Die Position der Vignette bleibt erhalten. Danach lässt sich jeder Regler ändern; die Änderungen bleiben, bis eine andere Voreinstellung gewählt wird.",
        preset_custom = "Eigene Einstellungen",
        apply_preset = "Voreinstellung erneut anwenden",
        inner_radius = "Innerer Radius",
        inner_radius_desc = "Hier beginnt die Vignette. Alles innerhalb dieses Radius bleibt unverändert.",
        outer_radius = "Äußerer Radius",
        outer_radius_desc = "Hier erreicht die Vignette ihre volle Stärke. Ein größerer Abstand zum inneren Radius ergibt einen weicheren Verlauf.",
        opacity = "Deckkraft",
        opacity_desc = "Stärke der Vignette.",
        position = "Position",
        center_x = "Zentrum X",
        center_y = "Zentrum Y",
        form = "Form",
        shape_type = "Form-Typ",
        shape_oval = "Oval",
        shape_rectangle = "Rechteck",
        shape_diamond = "Diamant",
        shape_star = "Stern",
        shape_strength = "Form-Stärke",
        shape_strength_desc = "Skaliert Rechteck, Diamant und Stern. Höhere Werte ziehen die Vignette nach innen.",
        rotation = "Rotation",
        aspect_ratio = "Seitenverhältnis",
        aspect_ratio_desc = "Über 1 wird die Vignette schmaler, unter 1 breiter.",
        use_color = "Eigene Farbe",
        vignette_color = "Vignettenfarbe",
        blend_mode = "Mischungsmodus",
        blend_normal = "Normal",
        blend_multiply = "Multiplizieren",
        blend_screen = "Negativ multiplizieren",
        blend_overlay = "Ineinanderkopieren",
        classic = "Klassische Abdunklung (Vignetter 2.0)",
        classic_desc = "Zeichnet die dunkle Vignette wie Version 2.0: Die Bildmitte wird heller, die oberen und unteren Zeilen dunkler, und die Ränder werden durchscheinend. Bei Filtern, die in 2.0 eingestellt wurden, ist das automatisch angehakt, damit sie ihr Aussehen behalten. Wirkt nur, solange „Eigene Farbe“ aus ist.",
        info = "Vignetter %s · innerhalb des inneren Radius bleibt das Bild unverändert, am äußeren Radius hat die Vignette ihre volle Stärke.",
        description = "Vignette-Filter mit vier Formen, Farb-Mischmodi und %d Voreinstellungen.",
        how_to = "Hinzufügen über <i>Filter &rarr; + &rarr; %s</i> an jeder Quelle oder Szene.",
        -- presets
        cinematic = "Kinematischer Look", sepia = "Sepia-Ton", oval = "Ovale Vignette", dramatic = "Dramatischer Kontrast",
        vintage = "Vintage Look", horror = "Horror/Mystery", dream = "Traum-Sequenz", focus = "Fokus-Vignette",
        glowing = "Leuchtende Ränder", cyberpunk = "Cyberpunk", split = "Split-Toning", retro = "Retro-Gaming",
        oldfilm = "Alter Film", sunset = "Sonnenuntergang", duotone = "Duotone", neon = "Neon-Lichter",
    },
}

local function current_lang()
    local locale = obs.obs_get_locale and obs.obs_get_locale() or "en-US"
    if type(locale) == "string" and locale:sub(1, 2):lower() == "de" then
        return "de-DE"
    end
    return "en-US"
end

local function tr(key)
    return L10N[current_lang()][key] or L10N["en-US"][key] or key
end

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------
local SHAPE_OVAL, SHAPE_RECTANGLE, SHAPE_DIAMOND, SHAPE_STAR = 0, 1, 2, 3
local BLEND_NORMAL, BLEND_MULTIPLY, BLEND_SCREEN, BLEND_OVERLAY = 0, 1, 2, 3

-- OBS colour properties store 0xAABBGGRR.
local function rgb_to_int(r, g, b)
    local function byte(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
    return 0xFF000000 + byte(b) * 65536 + byte(g) * 256 + byte(r)
end

local function int_to_rgb(value)
    return bit.band(value, 0xFF) / 255, bit.band(bit.rshift(value, 8), 0xFF) / 255, bit.band(bit.rshift(value, 16), 0xFF) / 255
end

-- Slider settings (double). `look` marks what a preset may change.
local SLIDERS = {
    { key = "inner_radius",   def = 0.9, min = 0.0, max = 5.0,   step = 0.001, look = true,  desc = "inner_radius_desc" },
    { key = "outer_radius",   def = 1.5, min = 0.0, max = 5.0,   step = 0.001, look = true,  desc = "outer_radius_desc" },
    { key = "opacity",        def = 0.8, min = 0.0, max = 1.0,   step = 0.001, look = true,  desc = "opacity_desc" },
    { key = "center_x",       def = 0.5, min = 0.0, max = 1.0,   step = 0.01,  look = false },
    { key = "center_y",       def = 0.5, min = 0.0, max = 1.0,   step = 0.01,  look = false },
    { key = "shape_strength", def = 1.0, min = 0.5, max = 2.0,   step = 0.01,  look = true,  desc = "shape_strength_desc" },
    { key = "rotation",       def = 0.0, min = 0.0, max = 360.0, step = 1.0,   look = true },
    { key = "aspect_ratio",   def = 1.0, min = 0.5, max = 2.0,   step = 0.01,  look = true,  desc = "aspect_ratio_desc" },
}
local SLIDER_BY_KEY = {}
for _, def in ipairs(SLIDERS) do SLIDER_BY_KEY[def.key] = def end

local DEFAULT_COLOR = rgb_to_int(0, 0, 0)

-- Every preset is complete: what it does not name falls back to the default,
-- so nothing is left over from the preset chosen before.
local PRESETS = {
    { id = "cinematic", v = { inner_radius = 0.75, outer_radius = 1.8, opacity = 0.85, aspect_ratio = 1.3 } },
    { id = "sepia",     v = { inner_radius = 0.8, outer_radius = 2.0, opacity = 0.7, color = { 0.5, 0.35, 0.2 }, blend_mode = BLEND_MULTIPLY } },
    { id = "oval",      v = { inner_radius = 0.85, outer_radius = 1.6, opacity = 0.75, aspect_ratio = 1.6 } },
    { id = "dramatic",  v = { inner_radius = 0.65, outer_radius = 1.3, opacity = 0.95, color = { 0.0, 0.0, 0.02 }, blend_mode = BLEND_MULTIPLY, shape_strength = 1.2 } },
    { id = "vintage",   v = { inner_radius = 0.8, outer_radius = 2.2, opacity = 0.65, color = { 0.4, 0.25, 0.1 }, blend_mode = BLEND_OVERLAY, shape_strength = 0.9 } },
    { id = "horror",    v = { inner_radius = 0.6, outer_radius = 1.4, opacity = 0.9, color = { 0.02, 0.05, 0.15 }, blend_mode = BLEND_MULTIPLY, shape_type = SHAPE_RECTANGLE, shape_strength = 1.3 } },
    { id = "dream",     v = { inner_radius = 0.7, outer_radius = 2.5, opacity = 0.5, color = { 0.9, 0.9, 1.0 }, blend_mode = BLEND_SCREEN, shape_strength = 0.8 } },
    { id = "focus",     v = { inner_radius = 0.3, outer_radius = 0.8, opacity = 0.85, shape_strength = 1.5 } },
    { id = "glowing",   v = { inner_radius = 0.6, outer_radius = 1.5, opacity = 0.7, color = { 0.9, 0.7, 0.3 }, blend_mode = BLEND_SCREEN, shape_strength = 1.2 } },
    { id = "cyberpunk", v = { inner_radius = 0.5, outer_radius = 1.8, opacity = 0.8, color = { 0.0, 0.5, 0.9 }, blend_mode = BLEND_OVERLAY, shape_type = SHAPE_RECTANGLE, shape_strength = 1.5, rotation = 30.0, aspect_ratio = 1.2 } },
    { id = "split",     v = { inner_radius = 0.1, outer_radius = 1.2, opacity = 0.6, color = { 0.8, 0.3, 0.1 }, blend_mode = BLEND_SCREEN, shape_type = SHAPE_DIAMOND, shape_strength = 1.7, rotation = 45.0 } },
    { id = "retro",     v = { inner_radius = 0.6, outer_radius = 1.0, opacity = 0.75, color = { 0.4, 0.0, 0.4 }, blend_mode = BLEND_MULTIPLY, shape_type = SHAPE_STAR, shape_strength = 1.8, rotation = 15.0, aspect_ratio = 1.05 } },
    { id = "oldfilm",   v = { inner_radius = 0.4, outer_radius = 1.5, opacity = 0.9, color = { 0.1, 0.08, 0.05 }, blend_mode = BLEND_MULTIPLY, aspect_ratio = 0.9 } },
    { id = "sunset",    v = { inner_radius = 0.8, outer_radius = 2.0, opacity = 0.65, color = { 0.95, 0.5, 0.2 }, blend_mode = BLEND_SCREEN, shape_strength = 1.2, aspect_ratio = 1.6 } },
    { id = "duotone",   v = { inner_radius = 0.2, outer_radius = 1.0, opacity = 0.8, color = { 0.1, 0.5, 0.7 }, blend_mode = BLEND_OVERLAY, shape_type = SHAPE_DIAMOND, shape_strength = 1.4 } },
    { id = "neon",      v = { inner_radius = 0.5, outer_radius = 1.2, opacity = 0.7, color = { 0.9, 0.1, 0.9 }, blend_mode = BLEND_SCREEN, shape_type = SHAPE_RECTANGLE, shape_strength = 1.6, rotation = 45.0 } },
}
local PRESET_BY_ID = {}
for _, preset in ipairs(PRESETS) do PRESET_BY_ID[preset.id] = preset end

local function apply_preset(settings, preset)
    local v = preset.v
    for _, def in ipairs(SLIDERS) do
        if def.look then
            local value = v[def.key]
            if value == nil then value = def.def end
            obs.obs_data_set_double(settings, def.key, value)
        end
    end
    obs.obs_data_set_int(settings, "shape_type", v.shape_type or SHAPE_OVAL)
    obs.obs_data_set_int(settings, "blend_mode", v.blend_mode or BLEND_NORMAL)
    obs.obs_data_set_bool(settings, "use_color", v.color ~= nil)
    if v.color then
        obs.obs_data_set_int(settings, "vignette_color", rgb_to_int(v.color[1], v.color[2], v.color[3]))
    else
        obs.obs_data_set_int(settings, "vignette_color", DEFAULT_COLOR)
    end
end

local SETTINGS_VERSION = 3
local V2_KEYS = {
    "inner_radius", "outer_radius", "opacity", "center_x", "center_y", "aspect_ratio", "blend_mode", "shape_type",
    "shape_strength", "rotation", "use_color", "preset_selection", "vignette_color_r", "vignette_color_g", "vignette_color_b",
}

-- Settings written by Vignetter 2.0 carry no version. A filter that was adjusted
-- in 2.0 keeps the 2.0 rendering of the dark vignette, so existing scenes look
-- the same after the update. The colour was three sliders then, and there was no
-- record of which preset had already been applied.
local function migrate_settings(settings)
    if obs.obs_data_get_int(settings, "settings_version") >= SETTINGS_VERSION then return end
    for _, key in ipairs(V2_KEYS) do
        if obs.obs_data_has_user_value(settings, key) then
            if not obs.obs_data_has_user_value(settings, "classic") then obs.obs_data_set_bool(settings, "classic", true) end
            break
        end
    end
    obs.obs_data_set_int(settings, "settings_version", SETTINGS_VERSION)

    local had_rgb = false
    for _, key in ipairs({ "vignette_color_r", "vignette_color_g", "vignette_color_b" }) do
        if obs.obs_data_has_user_value(settings, key) then had_rgb = true end
    end
    if had_rgb then
        if not obs.obs_data_has_user_value(settings, "vignette_color") then
            obs.obs_data_set_int(settings, "vignette_color", rgb_to_int(
                obs.obs_data_get_double(settings, "vignette_color_r"),
                obs.obs_data_get_double(settings, "vignette_color_g"),
                obs.obs_data_get_double(settings, "vignette_color_b")))
        end
        obs.obs_data_erase(settings, "vignette_color_r")
        obs.obs_data_erase(settings, "vignette_color_g")
        obs.obs_data_erase(settings, "vignette_color_b")
    end
    if obs.obs_data_has_user_value(settings, "preset_selection") and
       not obs.obs_data_has_user_value(settings, "preset_applied") then
        obs.obs_data_set_string(settings, "preset_applied", obs.obs_data_get_string(settings, "preset_selection"))
    end
end

-- ---------------------------------------------------------------------------
-- Shader (HLSL dialect; libobs translates it for OpenGL and Metal).
-- Kept to what all three back ends accept: float uniforms only, float literals
-- everywhere, no comparison or ?: on vectors, no matrix constructors.
-- ---------------------------------------------------------------------------
local shader_code = [[
uniform float4x4 ViewProj;
uniform texture2d image;

uniform float inner_radius;
uniform float outer_radius;
uniform float opacity;
uniform float2 center;
uniform float aspect_ratio;
uniform float shape_type;        // 0 oval, 1 rectangle, 2 diamond, 3 star
uniform float shape_strength;
uniform float2 rotation;         // x = sin, y = cos of the angle
uniform float use_color;
uniform float blend_mode;        // 0 normal, 1 multiply, 2 screen, 3 overlay
uniform float4 vignette_color;   // rgb, w unused
uniform float classic;

sampler_state imageSampler {
    Filter   = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

struct VertData {
    float4 pos : POSITION;
    float2 uv  : TEXCOORD0;
};

VertData VSDefault(VertData v_in)
{
    VertData vert_out;
    vert_out.pos = mul(float4(v_in.pos.xyz, 1.0), ViewProj);
    vert_out.uv  = v_in.uv;
    return vert_out;
}

// Distance of a pixel from the centre, measured in the selected shape.
float shape_distance(float2 uv)
{
    float2 d = uv - center;
    float2 p = float2(d.x * rotation.y + d.y * rotation.x, d.y * rotation.y - d.x * rotation.x);
    float2 a = abs(float2(p.x * aspect_ratio * 2.0, p.y * 2.0));

    float dist = length(a);
    if (shape_type > 2.5) {
        float angle = atan2(a.y, a.x + 0.000001) * 5.0;
        dist = dist * (0.8 + 0.2 * sin(angle)) * shape_strength;
    } else if (shape_type > 1.5) {
        dist = (a.x + a.y) * 0.7 * shape_strength;
    } else if (shape_type > 0.5) {
        dist = max(a.x, a.y) * shape_strength;
    }
    return dist;
}

float4 PSVignette(VertData v_in) : TARGET
{
    // OBS hands filters premultiplied alpha.
    float4 c = image.Sample(imageSampler, v_in.uv);

    float dist = shape_distance(v_in.uv);
    float falloff = max(dist - inner_radius, 0.0) / max(outer_radius - inner_radius, 0.01);
    float factor = clamp(1.0 - falloff, 0.0, 1.0);
    float amount = (1.0 - factor) * opacity;

    if (use_color > 0.5) {
        float3 s = c.rgb / max(c.a, 0.0001);
        float3 col = vignette_color.rgb;
        float3 o = lerp(s, col, amount);
        if (blend_mode > 2.5) {
            float3 b = lerp(float3(0.5, 0.5, 0.5), col, amount);
            float3 lo = 2.0 * s * b;
            float3 hi = float3(1.0, 1.0, 1.0) - 2.0 * (float3(1.0, 1.0, 1.0) - s) * (float3(1.0, 1.0, 1.0) - b);
            o = lerp(lo, hi, step(float3(0.5, 0.5, 0.5), s));
        } else if (blend_mode > 1.5) {
            o = float3(1.0, 1.0, 1.0) - (float3(1.0, 1.0, 1.0) - s) * (float3(1.0, 1.0, 1.0) - col * amount);
        } else if (blend_mode > 0.5) {
            o = s * lerp(float3(1.0, 1.0, 1.0), col, amount);
        }
        return float4(o * c.a, c.a);
    }

    if (classic > 0.5) {
        float vertical = 0.5 + sin(v_in.uv.y * 3.14159265) * 0.9;
        return c * (1.0 - opacity) + c * (factor * vertical * opacity);
    }

    return float4(c.rgb * (1.0 - amount), c.a);
}

technique Draw
{
    pass
    {
        vertex_shader = VSDefault(v_in);
        pixel_shader  = PSVignette(v_in);
    }
}
]]

local FLOAT_PARAMS = {
    "inner_radius", "outer_radius", "opacity", "aspect_ratio", "shape_type",
    "shape_strength", "use_color", "blend_mode", "classic",
}
local VEC2_PARAMS = { "center", "rotation" }
local VEC4_PARAMS = { "vignette_color" }

-- ---------------------------------------------------------------------------
-- Filter
-- ---------------------------------------------------------------------------
local source_info = {}
source_info.id = "vignetter_filter"
source_info.type = obs.OBS_SOURCE_TYPE_FILTER
source_info.output_flags = bit.bor(obs.OBS_SOURCE_VIDEO, obs.OBS_SOURCE_CUSTOM_DRAW)

source_info.get_name = function()
    return tr("filter_name")
end

source_info.get_defaults = function(settings)
    for _, def in ipairs(SLIDERS) do
        obs.obs_data_set_default_double(settings, def.key, def.def)
    end
    obs.obs_data_set_default_int(settings, "shape_type", SHAPE_OVAL)
    obs.obs_data_set_default_int(settings, "blend_mode", BLEND_NORMAL)
    obs.obs_data_set_default_bool(settings, "use_color", false)
    obs.obs_data_set_default_int(settings, "vignette_color", DEFAULT_COLOR)
    obs.obs_data_set_default_bool(settings, "classic", false)
    obs.obs_data_set_default_string(settings, "preset_selection", "")
    obs.obs_data_set_default_string(settings, "preset_applied", "")
end

source_info.update = function(data, settings)
    if not data then return end
    local v = data.v
    for _, def in ipairs(SLIDERS) do
        v[def.key] = obs.obs_data_get_double(settings, def.key)
    end
    v.shape_type = obs.obs_data_get_int(settings, "shape_type")
    v.blend_mode = obs.obs_data_get_int(settings, "blend_mode")
    v.use_color = obs.obs_data_get_bool(settings, "use_color")
    v.classic = obs.obs_data_get_bool(settings, "classic")
    v.color_r, v.color_g, v.color_b = int_to_rgb(obs.obs_data_get_int(settings, "vignette_color"))
    data.dirty = true
end

source_info.create = function(settings, source)
    local data = {
        source = source,
        v = {},
        params = {},
        dirty = true,
        vec2 = obs.vec2(),
        vec4 = obs.vec4(),
    }
    migrate_settings(settings)
    -- The shader is built on first render: the graphics context is active there.
    source_info.update(data, settings)
    return data
end

source_info.destroy = function(data)
    if not data then return end
    if data.effect then
        obs.obs_enter_graphics()
        pcall(obs.gs_effect_destroy, data.effect)
        obs.obs_leave_graphics()
        data.effect = nil
    end
end

-- A Lua filter must report its size: obs-scripting always installs the size
-- callbacks, and without a Lua function they return 0. OBS asks a source for its
-- size through its first filter, so the source would become invisible.
local function target_size(data, getter)
    if not data or not data.source then return 0 end
    local target = obs.obs_filter_get_target(data.source)
    if target == nil then return 0 end
    return getter(target) or 0
end

source_info.get_width = function(data)
    return target_size(data, obs.obs_source_get_base_width)
end

source_info.get_height = function(data)
    return target_size(data, obs.obs_source_get_base_height)
end

local function ensure_effect(data)
    if data.effect or data.invalid then return end
    local ok, err = pcall(function()
        data.effect = obs.gs_effect_create(shader_code, "vignetter", nil)
        if not data.effect then error("gs_effect_create returned nil") end
        local zero2, zero4 = data.vec2, data.vec4
        zero2.x, zero2.y = 0, 0
        zero4.x, zero4.y, zero4.z, zero4.w = 0, 0, 0, 0
        -- Direct3D 11 drops every draw call as long as one constant of the shader
        -- has never been set, so each one gets a value right away.
        local function fetch(name, prime)
            local param = obs.gs_effect_get_param_by_name(data.effect, name)
            if not param then error("shader parameter missing: " .. name) end
            data.params[name] = param
            prime(param)
        end
        for _, name in ipairs(FLOAT_PARAMS) do fetch(name, function(p) obs.gs_effect_set_float(p, 0.0) end) end
        for _, name in ipairs(VEC2_PARAMS) do fetch(name, function(p) obs.gs_effect_set_vec2(p, zero2) end) end
        for _, name in ipairs(VEC4_PARAMS) do fetch(name, function(p) obs.gs_effect_set_vec4(p, zero4) end) end
        log_info("v" .. VERSION .. " shader ready")
    end)
    if not ok then
        if data.effect then pcall(obs.gs_effect_destroy, data.effect) end
        data.effect = nil
        data.invalid = true
        log_error("shader could not be created, the filter is bypassed: " .. tostring(err))
    end
    data.dirty = true
end

local function upload_params(data)
    if not data.dirty then return end
    local params, v = data.params, data.v
    obs.gs_effect_set_float(params.inner_radius, v.inner_radius)
    obs.gs_effect_set_float(params.outer_radius, v.outer_radius)
    obs.gs_effect_set_float(params.opacity, v.opacity)
    obs.gs_effect_set_float(params.aspect_ratio, v.aspect_ratio)
    obs.gs_effect_set_float(params.shape_type, v.shape_type)
    obs.gs_effect_set_float(params.shape_strength, v.shape_strength)
    obs.gs_effect_set_float(params.use_color, v.use_color and 1.0 or 0.0)
    obs.gs_effect_set_float(params.blend_mode, v.blend_mode)
    obs.gs_effect_set_float(params.classic, v.classic and 1.0 or 0.0)

    local t2 = data.vec2
    t2.x, t2.y = v.center_x, v.center_y
    obs.gs_effect_set_vec2(params.center, t2)
    local angle = math.rad(v.rotation)
    t2.x, t2.y = math.sin(angle), math.cos(angle)
    obs.gs_effect_set_vec2(params.rotation, t2)

    local t4 = data.vec4
    t4.x, t4.y, t4.z, t4.w = v.color_r, v.color_g, v.color_b, 1.0
    obs.gs_effect_set_vec4(params.vignette_color, t4)
    data.dirty = false
end

source_info.video_render = function(data)
    if not data or not data.source then return end
    ensure_effect(data)
    local target = obs.obs_filter_get_target(data.source)
    local width = target and obs.obs_source_get_base_width(target) or 0
    local height = target and obs.obs_source_get_base_height(target) or 0
    if data.invalid or not data.effect or width == 0 or height == 0 then
        obs.obs_source_skip_video_filter(data.source)
        return
    end

    -- OBS owns the draw pass between begin and end; a Lua error while setting
    -- the uniforms must not leave it open.
    local begun = false
    local ok, err = pcall(function()
        begun = obs.obs_source_process_filter_begin(data.source, obs.GS_RGBA, obs.OBS_NO_DIRECT_RENDERING)
        if not begun then return end
        upload_params(data)
        obs.obs_source_process_filter_end(data.source, data.effect, width, height)
        begun = false
    end)
    if begun then
        pcall(obs.obs_source_process_filter_end, data.source, data.effect, width, height)
    end
    if not ok then
        data.render_errors = (data.render_errors or 0) + 1
        if data.render_errors <= 3 then log_error("render error: " .. tostring(err)) end
    end
end

-- ---------------------------------------------------------------------------
-- Properties
-- ---------------------------------------------------------------------------
local function add_slider(props, key)
    local def = SLIDER_BY_KEY[key]
    local prop = obs.obs_properties_add_float_slider(props, key, tr(key), def.min, def.max, def.step)
    if def.desc then obs.obs_property_set_long_description(prop, tr(def.desc)) end
    return prop
end

source_info.get_properties = function(data)
    local props = obs.obs_properties_create()

    -- Presets. OBS fires this callback every time the properties are built (for
    -- instance when the Filters dialog opens), not only when the user picks an
    -- entry. `preset_applied` remembers the last applied preset so that sliders
    -- changed afterwards are not reset.
    local preset_list = obs.obs_properties_add_list(props, "preset_selection", tr("presets"),
        obs.OBS_COMBO_TYPE_LIST, obs.OBS_COMBO_FORMAT_STRING)
    obs.obs_property_set_long_description(preset_list, tr("presets_desc"))
    obs.obs_property_list_add_string(preset_list, tr("preset_custom"), "")
    for _, preset in ipairs(PRESETS) do
        obs.obs_property_list_add_string(preset_list, tr(preset.id), preset.id)
    end
    obs.obs_property_set_modified_callback(preset_list, function(_, _, settings)
        local id = obs.obs_data_get_string(settings, "preset_selection")
        if id == obs.obs_data_get_string(settings, "preset_applied") then return false end
        obs.obs_data_set_string(settings, "preset_applied", id)
        local preset = PRESET_BY_ID[id]
        if not preset then return false end
        apply_preset(settings, preset)
        if data and data.source then obs.obs_source_update(data.source, nil) end
        return true
    end)
    obs.obs_properties_add_button(props, "apply_preset_button", tr("apply_preset"), function()
        if not data or not data.source then return false end
        local settings = obs.obs_source_get_settings(data.source)
        local preset = PRESET_BY_ID[obs.obs_data_get_string(settings, "preset_selection")]
        if preset then
            apply_preset(settings, preset)
            obs.obs_source_update(data.source, nil)
        end
        obs.obs_data_release(settings)
        return preset ~= nil
    end)

    add_slider(props, "inner_radius")
    add_slider(props, "outer_radius")
    add_slider(props, "opacity")

    local position_group = obs.obs_properties_create()
    add_slider(position_group, "center_x")
    add_slider(position_group, "center_y")
    obs.obs_properties_add_group(props, "position_group", tr("position"), obs.OBS_GROUP_NORMAL, position_group)

    local shape_group = obs.obs_properties_create()
    local shape_list = obs.obs_properties_add_list(shape_group, "shape_type", tr("shape_type"),
        obs.OBS_COMBO_TYPE_LIST, obs.OBS_COMBO_FORMAT_INT)
    obs.obs_property_list_add_int(shape_list, tr("shape_oval"), SHAPE_OVAL)
    obs.obs_property_list_add_int(shape_list, tr("shape_rectangle"), SHAPE_RECTANGLE)
    obs.obs_property_list_add_int(shape_list, tr("shape_diamond"), SHAPE_DIAMOND)
    obs.obs_property_list_add_int(shape_list, tr("shape_star"), SHAPE_STAR)
    add_slider(shape_group, "shape_strength")
    add_slider(shape_group, "rotation")
    add_slider(shape_group, "aspect_ratio")
    -- The strength does nothing for the oval, so the slider is hidden there.
    obs.obs_property_set_modified_callback(shape_list, function(group_props, _, settings)
        local strength = obs.obs_properties_get(group_props, "shape_strength")
        if strength then
            obs.obs_property_set_visible(strength, obs.obs_data_get_int(settings, "shape_type") ~= SHAPE_OVAL)
        end
        return true
    end)
    obs.obs_properties_add_group(props, "shape_group", tr("form"), obs.OBS_GROUP_NORMAL, shape_group)

    -- Checkable group: its tick box is the setting "use_color".
    local color_group = obs.obs_properties_create()
    obs.obs_properties_add_color(color_group, "vignette_color", tr("vignette_color"))
    local blend_list = obs.obs_properties_add_list(color_group, "blend_mode", tr("blend_mode"),
        obs.OBS_COMBO_TYPE_LIST, obs.OBS_COMBO_FORMAT_INT)
    obs.obs_property_list_add_int(blend_list, tr("blend_normal"), BLEND_NORMAL)
    obs.obs_property_list_add_int(blend_list, tr("blend_multiply"), BLEND_MULTIPLY)
    obs.obs_property_list_add_int(blend_list, tr("blend_screen"), BLEND_SCREEN)
    obs.obs_property_list_add_int(blend_list, tr("blend_overlay"), BLEND_OVERLAY)
    obs.obs_properties_add_group(props, "use_color", tr("use_color"), obs.OBS_GROUP_CHECKABLE, color_group)

    local classic = obs.obs_properties_add_bool(props, "classic", tr("classic"))
    obs.obs_property_set_long_description(classic, tr("classic_desc"))

    obs.obs_properties_add_text(props, "info", string.format(tr("info"), VERSION), obs.OBS_TEXT_INFO)
    return props
end

-- ---------------------------------------------------------------------------
-- Script entry points
-- ---------------------------------------------------------------------------
function script_description()
    return string.format(
        "<b>%s</b> v%s<br/>%s<br/><br/>%s<br/>" ..
        "<a href=\"https://github.com/The-Geek-Freaks/Vignetter\">GitHub</a> &middot; " ..
        "<a href=\"https://tgf.click/discord\">Discord</a>",
        tr("filter_name"), VERSION, string.format(tr("description"), #PRESETS),
        string.format(tr("how_to"), tr("filter_name")))
end

function script_load(settings)
    obs.obs_register_source(source_info)
    log_info("Vignetter v" .. VERSION .. " registered")
end

-- Test hook: only active when the test environment sets this global before loading.
if rawget(_G, "VIGNETTER_TEST_HOOK") then
    VIGNETTER_TEST_HOOK({
        VERSION = VERSION, L10N = L10N, SLIDERS = SLIDERS, PRESETS = PRESETS, PRESET_BY_ID = PRESET_BY_ID,
        shader_code = shader_code, source_info = source_info, apply_preset = apply_preset,
        migrate_settings = migrate_settings, rgb_to_int = rgb_to_int, int_to_rgb = int_to_rgb, tr = tr,
        FLOAT_PARAMS = FLOAT_PARAMS, VEC2_PARAMS = VEC2_PARAMS, VEC4_PARAMS = VEC4_PARAMS,
    })
end
