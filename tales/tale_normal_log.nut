// mode: campaign seed=bbtest-battle fresh=1
// matrix: vanilla, reforged
// mods: mod_compact_combat_log@.. mod_msu
//       reforged: mod_reforged
// needs: ui

// With "Compact combat log" off the log is the game's own, the battle report still has it all

local module = "Screens.TacticalScreen.mTopbarEventLogModule";
local ours = ".cl-entry, .cl-tab-bar, .cl-tool-strip, .cl-table-header, .cl-table-panel,"
    + " .cl-log-frame, .cl-plain-entry";
// what the page is sent as the game's lines, blank ones too
local spy = "(function () { window.GameLines = []; var m = " + module + ", log = m.log;"
    + " m.log = function (_text) { window.GameLines.push(_text); log.call(this, _text); };"
    + " return true })()";

local function set(_id, _value) {
    ::CompactLog.Mod.ModSettings.getSetting(_id).set(_value);
}
// Fights a battle, then what look() gives is put to state.got
local function fight(t, _look) {
    t.state.got <- null;
    ::Tales.toughen();
    local steps = [::Tales.wait(30), @(t) t.js(spy)];
    foreach (i in [0, 1, 2]) steps.extend([function (t) {
        local bro = ::World.getPlayerRoster().getAll()[0], foe = ::Tales.hostiles()[0];
        local info = clone ::Const.Tactical.HitInfo;
        info.DamageRegular = 1;
        info.DamageArmor = 5;
        info.DamageDirect = 0.0;
        info.BodyPart = ::Const.BodyPart.Body;
        foe.onDamageReceived(bro, ::Tales.attack(bro), info);
        ::Tactical.EventLog.log("A line of another mod");
    }, ::Tales.wait(10)]);
    steps.push(@(t) t.state.got = _look(t));
    return t.battle({entities = ::Tales.thugs(1), maxFrames = 6000,
        player = ::Tales.scripted(steps, @() ::World.getPlayerRoster().getAll()[0], @() true)});
}
local function look(t) {
    return {
        ours = t.js("$('.topbar-event-log-module').find('" + ours + "').length > 0")
        blank = t.js("window.GameLines.filter(function (l) {"
            + " return l.indexOf('\\nA line of another mod') === 0 }).length")
        uses = t.js("CompactLog.History.Uses.length > 0")
        report = t.js(module + ".mCLLinesContainer.children('.cl-entry').length > 0")
    };
}

test("the log is the game's own, the report has the battle", function (t) {
    set("Enabled", false);
    yield fight(t, look);
    local got = t.state.got;
    t.eq([got.ours, got.blank, got.uses, got.report], [false, 3, true, true]);
});

test("switched on, the log is compact again in the next battle", function (t) {
    set("Enabled", true);
    yield fight(t, look);
    local got = t.state.got;
    t.eq([got.ours, got.blank, got.uses, got.report], [true, 0, true, true]);
});
