package main

import (
	"context"
	"slices"
	"sync"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Note struct {
	ID      int64     `json:"id"`
	Text    string    `json:"text"`
	Created time.Time `json:"created"`
}

// Notes keeps the notes, List returns the latest 20
type Notes interface {
	Name() string
	List(ctx context.Context) ([]Note, error)
	Add(ctx context.Context, text string) error
}

func openNotes(ctx context.Context, databaseURL string) (Notes, error) {
	if databaseURL == "" {
		return &memoryNotes{}, nil
	}
	pool, err := pgxpool.New(ctx, databaseURL)
	if err != nil {
		return nil, err
	}
	_, err = pool.Exec(ctx, `CREATE TABLE IF NOT EXISTS note (
		id bigserial PRIMARY KEY,
		text varchar(200) NOT NULL,
		created timestamptz NOT NULL DEFAULT now()
	)`)
	if err != nil {
		return nil, err
	}
	return &databaseNotes{pool}, nil
}

type databaseNotes struct {
	pool *pgxpool.Pool
}

func (n *databaseNotes) Name() string {
	return "PostgreSQL"
}

func (n *databaseNotes) List(ctx context.Context) ([]Note, error) {
	rows, err := n.pool.Query(ctx, "SELECT id, text, created FROM note ORDER BY id DESC LIMIT 20")
	if err != nil {
		return nil, err
	}
	return pgx.CollectRows(rows, pgx.RowToStructByPos[Note])
}

func (n *databaseNotes) Add(ctx context.Context, text string) error {
	_, err := n.pool.Exec(ctx, "INSERT INTO note (text) VALUES ($1)", text)
	return err
}

type memoryNotes struct {
	mutex sync.Mutex
	notes []Note
}

func (n *memoryNotes) Name() string {
	return "none (kept in memory)"
}

func (n *memoryNotes) List(context.Context) ([]Note, error) {
	n.mutex.Lock()
	defer n.mutex.Unlock()
	latest := append([]Note{}, n.notes[max(0, len(n.notes)-20):]...)
	slices.Reverse(latest)
	return latest, nil
}

func (n *memoryNotes) Add(_ context.Context, text string) error {
	n.mutex.Lock()
	defer n.mutex.Unlock()
	n.notes = append(n.notes, Note{ID: int64(len(n.notes) + 1), Text: text, Created: time.Now()})
	return nil
}
