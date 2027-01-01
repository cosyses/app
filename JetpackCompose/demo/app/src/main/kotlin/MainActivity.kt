package com.example.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import java.io.File

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val store = NoteStore(File(filesDir, "notes"))
        setContent {
            AppTheme {
                NotesScreen(load = store::load, add = { store.add(it) })
            }
        }
    }
}
