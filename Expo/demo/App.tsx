import { version } from 'expo/package.json';
import { StatusBar } from 'expo-status-bar';
import { useEffect, useState } from 'react';
import {
  FlatList,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  TextInput,
  useColorScheme,
  View,
} from 'react-native';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';

import { addNote, loadNotes } from './notes';
import type { Note } from './notes';

const { major, minor, patch } = Platform.constants.reactNativeVersion;

export default function App() {
  const [notes, setNotes] = useState<Note[]>();
  const [text, setText] = useState('');
  const dark = useColorScheme() === 'dark';
  const color = { color: dark ? '#fff' : '#111' };

  useEffect(() => {
    loadNotes().then(setNotes);
  }, []);

  async function add() {
    setText('');
    setNotes(await addNote(text));
  }

  return (
    <SafeAreaProvider>
      <SafeAreaView
        style={[styles.screen, { backgroundColor: dark ? '#111' : '#fff' }]}
      >
        <StatusBar style="auto" />
        <Text accessibilityRole="header" style={[styles.title, color]}>
          Expo demo
        </Text>
        <Fact name="Expo" value={version} color={color} />
        <Fact
          name="React Native"
          value={`${major}.${minor}.${patch}`}
          color={color}
        />
        <Fact name="Storage" value="SQLite in the application" color={color} />
        <Text accessibilityRole="header" style={[styles.subtitle, color]}>
          Notes
        </Text>
        <TextInput
          accessibilityLabel="Note"
          placeholder="Note"
          placeholderTextColor="#888"
          maxLength={200}
          value={text}
          onChangeText={setText}
          onSubmitEditing={add}
          style={[styles.input, color]}
        />
        <Pressable
          accessibilityRole="button"
          onPress={add}
          style={styles.button}
        >
          <Text style={styles.buttonText}>Add</Text>
        </Pressable>
        {notes?.length === 0 && <Text style={color}>No notes yet.</Text>}
        <FlatList
          data={notes}
          keyExtractor={(note, index) => `${note.created}-${index}`}
          renderItem={({ item }) => (
            <View style={styles.note}>
              <Text style={color}>{item.text}</Text>
              <Text style={styles.time}>
                {new Date(item.created).toLocaleString()}
              </Text>
            </View>
          )}
        />
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

function Fact(props: { name: string; value: string; color: { color: string } }) {
  return (
    <View style={styles.fact}>
      <Text style={[styles.factName, props.color]}>{props.name}</Text>
      <Text style={props.color}>{props.value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, paddingHorizontal: 16 },
  title: { fontSize: 24, fontWeight: '600', marginVertical: 16 },
  subtitle: { fontSize: 20, fontWeight: '600', marginTop: 16 },
  fact: { flexDirection: 'row' },
  factName: { width: 112, fontWeight: '600' },
  input: {
    borderColor: '#888',
    borderRadius: 4,
    borderWidth: 1,
    marginVertical: 8,
    padding: 12,
  },
  button: {
    alignItems: 'center',
    backgroundColor: '#1f5fbf',
    borderRadius: 4,
    marginBottom: 16,
    padding: 12,
  },
  buttonText: { color: '#fff', fontWeight: '600' },
  note: {
    borderBottomColor: '#8886',
    borderBottomWidth: 1,
    paddingVertical: 8,
  },
  time: { color: '#888', fontSize: 12 },
});
