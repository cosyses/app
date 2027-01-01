using Demo.Data;
using Google.Protobuf.WellKnownTypes;
using Grpc.Core;

namespace App.Services;

/// <summary>The service described in Protos/notes.proto</summary>
public class NotesService(NoteContext context) : Notes.NotesBase
{
    public override async Task<Empty> Add(NewNote request, ServerCallContext call)
    {
        if (!await context.AddNoteAsync(request.Text))
        {
            throw new RpcException(new Status(StatusCode.InvalidArgument, "A note has 1 to 200 characters."));
        }
        return new Empty();
    }

    public override async Task<NoteList> List(Empty request, ServerCallContext call)
    {
        var list = new NoteList { Database = context.DatabaseName() };
        foreach (var note in await context.LatestNotesAsync())
        {
            var created = DateTime.SpecifyKind(note.Created, DateTimeKind.Utc);
            list.Notes.Add(new SavedNote { Id = note.Id, Text = note.Text, Created = Timestamp.FromDateTime(created) });
        }
        return list;
    }
}
