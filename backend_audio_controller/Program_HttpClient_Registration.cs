// Adicione no Program.cs (ou Startup.cs) do seu projeto .NET para registrar o HttpClient da ElevenLabs.
// Exemplo em Program.cs (ASP.NET Core 6+):
//
// builder.Services.AddHttpClient("ElevenLabs", client =>
// {
//     client.Timeout = TimeSpan.FromSeconds(30);
//     client.DefaultRequestHeaders.Accept.Add(new System.Net.Http.Headers.MediaTypeWithQualityHeaderValue("audio/mpeg"));
// });
