import platform

import django
from django.db import connection
from django.forms import ModelForm
from django.shortcuts import redirect, render

from .models import Note


class NoteForm(ModelForm):
    class Meta:
        model = Note
        fields = ["text"]


def index(request):
    form = NoteForm(request.POST or None)
    if request.method == "POST" and form.is_valid():
        form.save()
        return redirect("index")
    return render(
        request,
        "demo/index.html",
        {
            "form": form,
            "notes": Note.objects.all()[:20],
            "django_version": django.get_version(),
            "python_version": platform.python_version(),
            "database": connection.display_name,
        },
    )
