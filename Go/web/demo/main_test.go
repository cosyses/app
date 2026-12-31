package main

import (
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

func post(handler http.Handler, text string, origin string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodPost, "/notes", strings.NewReader(url.Values{"text": {text}}.Encode()))
	request.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	request.Header.Set("Origin", origin)
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response
}

func page(handler http.Handler) string {
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/", nil))
	return response.Body.String()
}

func TestAddsANote(t *testing.T) {
	handler := newHandler(&memoryNotes{})
	if response := post(handler, "First <note>", "http://example.com"); response.Code != http.StatusSeeOther {
		t.Fatalf("status %d", response.Code)
	}
	if !strings.Contains(page(handler), "First &lt;note&gt;") {
		t.Fatal("the note is missing on the page")
	}
}

func TestRefusesAnEmptyNote(t *testing.T) {
	if response := post(newHandler(&memoryNotes{}), " ", "http://example.com"); response.Code != http.StatusUnprocessableEntity {
		t.Fatalf("status %d", response.Code)
	}
}

func TestRefusesOtherSites(t *testing.T) {
	if response := post(newHandler(&memoryNotes{}), "Note", "http://evil.example"); response.Code != http.StatusForbidden {
		t.Fatalf("status %d", response.Code)
	}
}
