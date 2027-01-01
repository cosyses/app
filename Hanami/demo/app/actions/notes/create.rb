# frozen_string_literal: true

module Main
  module Actions
    module Notes
      class Create < Main::Action
        include Deps["repos.note_repo"]

        def handle(request, response)
          text = request.params[:text].to_s.strip
          halt 422, "A note has 1 to 200 characters." unless text.length.between?(1, 200)

          note_repo.create(text)
          response.redirect_to "/", status: 303
        end
      end
    end
  end
end
