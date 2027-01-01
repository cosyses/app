package com.example.app

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** The demo: versions, a form and the notes. Files are read and written outside of the thread that draws */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NotesScreen(load: () -> List<Note>, add: (String) -> List<Note>) {
    var notes by remember { mutableStateOf<List<Note>?>(null) }
    var text by rememberSaveable { mutableStateOf("") }
    val scope = rememberCoroutineScope()

    LaunchedEffect(Unit) {
        notes = withContext(Dispatchers.IO) { load() }
    }

    Scaffold(
        modifier = Modifier.imePadding(),
        topBar = { TopAppBar(title = { Text(stringResource(R.string.demo_title)) }) },
    ) { padding ->
        LazyColumn(
            modifier = Modifier.padding(padding).padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            item {
                Fact(stringResource(R.string.compose), BuildConfig.COMPOSE_VERSION)
                Fact(stringResource(R.string.storage), stringResource(R.string.storage_file))
            }
            item {
                Text(stringResource(R.string.notes), style = MaterialTheme.typography.titleLarge)
                OutlinedTextField(
                    value = text,
                    onValueChange = { text = it },
                    label = { Text(stringResource(R.string.note)) },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                )
                Button(
                    onClick = {
                        val newText = text
                        text = ""
                        scope.launch { notes = withContext(Dispatchers.IO) { add(newText) } }
                    },
                    modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
                ) {
                    Text(stringResource(R.string.add))
                }
            }
            if (notes?.isEmpty() == true) {
                item { Text(stringResource(R.string.no_notes)) }
            }
            items(notes.orEmpty()) { note ->
                ListItem(supportingContent = { Text(format(note.created)) }) {
                    Text(note.text)
                }
                HorizontalDivider()
            }
        }
    }
}

@Composable
private fun Fact(name: String, value: String) {
    Row {
        Text(name, modifier = Modifier.width(112.dp), fontWeight = FontWeight.Bold)
        Text(value)
    }
}

private fun format(time: Instant): String =
    DateTimeFormatter.ofLocalizedDateTime(FormatStyle.MEDIUM)
        .withZone(ZoneId.systemDefault())
        .format(time)

@Preview
@Composable
private fun NotesScreenPreview() {
    val notes = listOf(Note("A note", Instant.EPOCH))
    AppTheme {
        NotesScreen(load = { notes }, add = { notes })
    }
}
