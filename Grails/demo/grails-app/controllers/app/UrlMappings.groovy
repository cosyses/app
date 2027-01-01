package app

class UrlMappings {

    static mappings = {
        get '/'(controller: 'note', action: 'index')
        post '/notes'(controller: 'note', action: 'save')

        '/favicon.ico'(redirect: [uri: '/assets/favicon.ico', permanent: true])
        '500'(view: '/error')
        '404'(view: '/notFound')
    }
}
