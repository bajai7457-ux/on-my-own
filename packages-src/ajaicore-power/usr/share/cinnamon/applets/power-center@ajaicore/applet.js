const Applet = imports.ui.applet;
const GLib = imports.gi.GLib;
const Mainloop = imports.mainloop;
const Util = imports.misc.util;

function fmt(val, suffix) {
    if (val === null || val === undefined || val === "") return "N/A";
    return `${val}${suffix}`;
}

function AjaiCorePowerApplet(metadata, orientation, panel_height, instance_id) {
    this._init(metadata, orientation, panel_height, instance_id);
}

AjaiCorePowerApplet.prototype = {
    __proto__: Applet.TextApplet.prototype,

    _init: function(metadata, orientation, panel_height, instance_id) {
        Applet.TextApplet.prototype._init.call(this, orientation, panel_height, instance_id);
        this.set_applet_label("CPU: N/A | GPU: N/A | RAM: N/A");
        this.set_applet_tooltip("Click to open AjaiCore Power Center");
        this._timeout = null;
        this._destroyed = false;
        this._refresh();
    },

    on_applet_clicked: function() {
        Util.spawnCommandLine("/usr/local/bin/ajaicore-power-center");
    },

    _refresh: function() {
        if (this._destroyed) return;
        try {
            let [ok, stdout] = GLib.spawn_command_line_sync("/usr/local/bin/ajaicore-power-sensors");
            if (ok && stdout) {
                let d = JSON.parse(stdout.toString());
                let cpuT = fmt(d.cpu_temp_c, "°C");
                let cpuW = fmt(d.cpu_watts, "W");
                let cpuU = fmt(d.cpu_usage_pct, "%");
                let gpuT = d.gpu_status === "suspended" ? "Sleep" : fmt(d.gpu_temp_c, "°C");
                let gpuW = d.gpu_status === "suspended" ? "0W" : fmt(d.gpu_watts, "W");
                let gpuU = d.gpu_status === "suspended" ? "0%" : fmt(d.gpu_usage_pct, "%");
                let ram = (d.ram_used_gb !== null && d.ram_total_gb !== null)
                    ? `${d.ram_used_gb}/${d.ram_total_gb}G` : "N/A";
                let gmem = d.gpu_mem || "N/A";
                this.set_applet_label(`CPU ${cpuT} ${cpuW} ${cpuU} | GPU ${gpuT} ${gpuW} ${gpuU} | RAM ${ram} | VRAM ${gmem}`);
                this.set_applet_tooltip(
                    `AjaiCore Power Center (updates every 2s, non-waking)\n` +
                    `CPU: ${cpuT} • ${cpuW} • ${cpuU}\n` +
                    `GPU (${d.gpu_status}): ${gpuT} • ${gpuW} • ${gpuU} • Mem: ${gmem}\n` +
                    `RAM: ${ram} • Battery draw: ${fmt(d.battery_watts, "W")}`
                );
            }
        } catch (e) {
            this.set_applet_label("Power Monitor: N/A");
        }
        this._timeout = Mainloop.timeout_add_seconds(2, () => {
            this._refresh();
            return false;
        });
    },

    on_applet_removed_from_panel: function() {
        this._destroyed = true;
        if (this._timeout) {
            Mainloop.source_remove(this._timeout);
            this._timeout = null;
        }
    }
};

function main(metadata, orientation, panel_height, instance_id) {
    return new AjaiCorePowerApplet(metadata, orientation, panel_height, instance_id);
}
