// Package design describes the API. After a change, "go generate ." writes the code in gen/ again.
package design

import . "goa.design/goa/v3/dsl"

var _ = API("app", func() {
	Title("App")
})

var _ = Service("status", func() {
	Method("show", func() {
		Result(func() {
			Attribute("status", String, "State of the application", func() {
				Example("ok")
			})
			Required("status")
		})
		HTTP(func() {
			GET("/")
		})
	})
})
