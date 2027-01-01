// Package design describes the API. After a change, "go generate ." writes the code in gen/ again.
package design

import . "goa.design/goa/v3/dsl"

var _ = API("notes", func() {
	Title("Notes")
})

var Note = Type("Note", func() {
	Attribute("id", Int64)
	Attribute("text", String, "Text of the note")
	Attribute("created", String, func() {
		Format(FormatDateTime)
	})
	Required("id", "text", "created")
})

var _ = Service("notes", func() {
	HTTP(func() {
		Path("/api/notes")
	})

	Method("list", func() {
		Description("The latest 20 notes")
		Result(ArrayOf(Note))
		HTTP(func() {
			GET("/")
		})
	})

	Method("add", func() {
		Payload(func() {
			Attribute("text", String, "Text of the note", func() {
				MinLength(1)
				MaxLength(200)
			})
			Required("text")
		})
		Error("invalid")
		HTTP(func() {
			POST("/")
			Response(StatusCreated)
			Response("invalid", StatusUnprocessableEntity)
		})
	})
})
