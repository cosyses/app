package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func addWithAPI(handler http.Handler, body string) int {
	request := httptest.NewRequest(http.MethodPost, "/api/notes", strings.NewReader(body))
	request.Header.Set("Content-Type", "application/json")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response.Code
}

func TestAPI(t *testing.T) {
	handler := newHandler(&memoryNotes{})
	if code := addWithAPI(handler, `{"text": "From the API"}`); code != http.StatusCreated {
		t.Fatalf("status %d", code)
	}
	if code := addWithAPI(handler, `{"text": ""}`); code < 400 || code > 499 {
		t.Fatalf("status %d of an empty note", code)
	}
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, "/api/notes", nil))
	var list []struct {
		ID      int64  `json:"id"`
		Text    string `json:"text"`
		Created string `json:"created"`
	}
	if err := json.Unmarshal(response.Body.Bytes(), &list); err != nil {
		t.Fatal(err)
	}
	if len(list) != 1 || list[0].ID != 1 || list[0].Text != "From the API" || list[0].Created == "" {
		t.Fatalf("notes %v", list)
	}
}
