// Moonly addition (not from TablePro): the plugin class is internal, so the host app needs a public way in.
import TableProPluginKit

public enum MySQLDriverFactory {
    public static func make(config: DriverConnectionConfig) -> any PluginDatabaseDriver {
        MySQLPluginDriver(config: config)
    }
}
