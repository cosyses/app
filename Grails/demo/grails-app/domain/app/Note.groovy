package app

class Note {

    String text
    Date dateCreated

    static constraints = {
        // Binding makes an empty text null, which is allowed by default
        text nullable: false, blank: false, maxSize: 200
    }

    static mapping = {
        version false
    }
}
