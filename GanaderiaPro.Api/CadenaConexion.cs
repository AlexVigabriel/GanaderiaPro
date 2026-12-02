using Npgsql;

namespace GanaderiaPro.Api;

// Los proveedores de PostgreSQL en la nube (Neon, Render, Supabase) entregan
// la conexión como URL: postgresql://usuario:clave@host/base?sslmode=require.
// Npgsql espera el formato clave=valor, así que la URL se traduce; una cadena
// que ya viene en ese formato se usa tal cual.
public static class CadenaConexion
{
    public static string? ANpgsql(string? cadena)
    {
        if (string.IsNullOrWhiteSpace(cadena) ||
            !(cadena.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase) ||
              cadena.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase)))
        {
            return cadena;
        }

        var url = new Uri(cadena);
        var credenciales = url.UserInfo.Split(':', 2);
        var constructor = new NpgsqlConnectionStringBuilder
        {
            Host = url.Host,
            Port = url.IsDefaultPort || url.Port <= 0 ? 5432 : url.Port,
            Database = Uri.UnescapeDataString(url.AbsolutePath.TrimStart('/')),
            Username = Uri.UnescapeDataString(credenciales[0]),
            Password = credenciales.Length > 1 ? Uri.UnescapeDataString(credenciales[1]) : null,
            // Los proveedores en la nube exigen conexión cifrada.
            SslMode = SslMode.Require,
        };
        return constructor.ConnectionString;
    }
}
