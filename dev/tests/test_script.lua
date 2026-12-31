-- Offline test of vignetter.lua against mock_obslua.lua (no OBS needed):
--   python dev/run_lua.py dev/tests/test_script.lua
local mock = require("mock_obslua")
package.loaded["obslua"] = mock
obslua = mock

local passed, failed = 0, 0
local function check(ok, name, detail)
    if ok then passed = passed + 1
    else
        failed = failed + 1
        print("FAIL " .. name .. (detail and ("  [" .. tostring(detail) .. "]") or ""))
    end
end
local function section(name) print("== " .. name) end
local function near(a, b) return math.abs(a - b) < 1e-9 end

local H
VIGNETTER_TEST_HOOK = function(t) H = t end
local script_file = arg and arg[2] or "vignetter.lua"
assert(loadfile(script_file))()
assert(H, "test hook not called")
script_load(nil)
local info = mock.registered

section("registration and translations")
check(info and info.id == "vignetter_filter", "filter id unchanged")
check(type(script_description()) == "string" and script_description():find(H.VERSION, 1, true), "description names the version")
for key in pairs(H.L10N["en-US"]) do
    check(H.L10N["de-DE"][key] ~= nil, "German text for " .. key)
end
for key in pairs(H.L10N["de-DE"]) do
    check(H.L10N["en-US"][key] ~= nil, "English text for " .. key)
end
for _, preset in ipairs(H.PRESETS) do
    check(H.L10N["en-US"][preset.id] ~= nil, "preset name for " .. preset.id)
end
check(#H.PRESETS == 16, "16 presets", #H.PRESETS)
mock.locale = "de-DE"; check(H.tr("opacity") == "Deckkraft", "German locale")
mock.locale = "fr-FR"; check(H.tr("opacity") == "Opacity", "other locales fall back to English")
mock.locale = "en-US"

section("colour conversion")
check(H.rgb_to_int(1, 0, 0) == 0xFF0000FF, "red is 0xFF0000FF (AABBGGRR)")
check(H.rgb_to_int(0, 0, 1) == 0xFFFF0000, "blue is 0xFFFF0000")
local r, g, b = H.int_to_rgb(H.rgb_to_int(0.2, 0.4, 0.6))
check(near(r, 51 / 255) and near(g, 102 / 255) and near(b, 153 / 255), "round trip")

section("render path")
local source, data, settings = mock.create_filter()
check(info.get_width(data) == 1920 and info.get_height(data) == 1080, "size follows the target")
local render = mock.render(source)
check(render and render.w == 1920, "first render draws (every shader constant set)")
local values = mock.last_effect.values
check(near(values.inner_radius, 0.9) and near(values.outer_radius, 1.5) and near(values.opacity, 0.8), "defaults uploaded")
check(values.use_color == 0 and values.classic == 0 and values.shape_type == 0, "flags uploaded as floats")
check(near(values.rotation[1], 0) and near(values.rotation[2], 1), "rotation uploaded as sin/cos")
for name, param in pairs(mock.last_effect.params) do
    if name ~= "ViewProj" and name ~= "image" then
        check(H.shader_code:find(name, 1, true) ~= nil and param.sets ~= nil, "parameter set: " .. name)
    end
end

mock.obs_data_set_double(settings, "rotation", 90)
mock.obs_data_set_int(settings, "vignette_color", H.rgb_to_int(1, 0.5, 0))
mock.obs_data_set_bool(settings, "use_color", true)
mock.obs_source_update(source, nil)
mock.render(source)
check(near(values.rotation[1], 1) and math.abs(values.rotation[2]) < 1e-9, "rotation 90 degrees")
check(near(values.vignette_color[1], 1) and near(values.vignette_color[2], 128 / 255) and values.vignette_color[3] == 0, "colour uploaded")
check(values.use_color == 1, "use_color uploaded")

local sets_before = mock.last_effect.params.opacity.sets
mock.render(source)
check(mock.last_effect.params.opacity.sets == sets_before, "unchanged settings are not uploaded again")

section("no target, no size")
local lonely, lonely_data = mock.create_filter(nil, { w = 0, h = 0 })
local skips = mock.calls.skip
mock.render(lonely)
check(mock.calls.skip == skips + 1 and lonely.last_render == nil, "0x0 target is skipped")
check(info.get_width(lonely_data) == 0, "0x0 target reports no size")
info.destroy(lonely_data)

section("shader that does not compile")
mock.fail_effect = true
local broken, broken_data = mock.create_filter()
skips = mock.calls.skip
mock.render(broken); mock.render(broken)
check(mock.calls.skip == skips + 2, "filter is bypassed, the source stays visible")
check(#mock.logs_matching("shader could not be created", mock.LOG_ERROR) == 1, "error logged once")
mock.fail_effect = false
info.destroy(broken_data)

section("presets")
local props = mock.open_properties(source)
check(mock.obs_data_get_string(settings, "preset_applied") == "", "opening the dialog applies nothing")
mock.pick(source, props, "center_x", 0.25)
mock.pick(source, props, "preset_selection", "cyberpunk")
check(near(mock.obs_data_get_double(settings, "inner_radius"), 0.5) and mock.obs_data_get_int(settings, "shape_type") == 1
    and near(mock.obs_data_get_double(settings, "rotation"), 30), "preset applied")
check(near(mock.obs_data_get_double(settings, "center_x"), 0.25), "position kept")
check(near(data.v.inner_radius, 0.5), "filter updated by the preset")
mock.pick(source, props, "opacity", 0.33)
mock.open_properties(source)
check(near(mock.obs_data_get_double(settings, "opacity"), 0.33), "reopening keeps changed sliders")
mock.pick(source, props, "preset_selection", "focus")
check(mock.obs_data_get_bool(settings, "use_color") == false and mock.obs_data_get_int(settings, "shape_type") == 0
    and near(mock.obs_data_get_double(settings, "rotation"), 0) and near(mock.obs_data_get_double(settings, "aspect_ratio"), 1),
    "next preset leaves nothing behind")
mock.pick(source, props, "opacity", 0.1)
check(mock.click(props, "apply_preset_button") == true and near(mock.obs_data_get_double(settings, "opacity"), 0.85), "apply again")
mock.pick(source, props, "preset_selection", "")
check(mock.click(props, "apply_preset_button") == false, "nothing to apply for 'custom'")
check(settings.refs == 1, "settings reference balanced", settings.refs)

section("shape strength is hidden for the oval")
props = mock.open_properties(source)
check(mock.obs_properties_get(props, "shape_strength").visible == false, "hidden for oval")
mock.pick(source, props, "shape_type", 2)
check(mock.obs_properties_get(props, "shape_strength").visible == true, "shown for diamond")

section("settings written by 2.0")
local old, _, old_settings = mock.create_filter({
    vignette_color_r = 0.5, vignette_color_g = 0.35, vignette_color_b = 0.2,
    use_color = true, preset_selection = "sepia", opacity = 0.44,
})
check(mock.obs_data_get_int(old_settings, "vignette_color") == H.rgb_to_int(0.5, 0.35, 0.2), "colour migrated")
check(not mock.obs_data_has_user_value(old_settings, "vignette_color_r"), "old colour keys removed")
mock.open_properties(old)
check(near(mock.obs_data_get_double(old_settings, "opacity"), 0.44), "old preset selection is not applied again")
check(mock.render(old) ~= nil, "migrated filter renders")
check(mock.obs_data_get_bool(old_settings, "classic") == true, "a filter adjusted in 2.0 keeps the 2.0 rendering")
local _, _, fresh_settings = mock.create_filter()
check(mock.obs_data_get_bool(fresh_settings, "classic") == false and mock.obs_data_get_int(fresh_settings, "settings_version") == 3,
    "a new filter uses the corrected rendering")
-- a copy of a 3.0 filter (OBS copies the settings, version included) must not turn classic
local _, _, copy_settings = mock.create_filter({ opacity = 0.5, settings_version = 3 })
check(mock.obs_data_get_bool(copy_settings, "classic") == false, "a copied 3.0 filter stays as it is")
local _, _, unticked = mock.create_filter({ opacity = 0.5, classic = false })
check(mock.obs_data_get_bool(unticked, "classic") == false, "an explicit choice is kept")

section("properties without an instance")
check(info.get_properties(nil) ~= nil, "get_properties(nil)")

section("destroy")
info.destroy(data)
check(data.effect == nil and mock.graphics_depth == 0, "resources released")
info.destroy(nil)

print(string.format("\n%d passed, %d failed", passed, failed))
if failed > 0 then error("tests failed") end
