class NotesController < ApplicationController
  def index
    @note = Note.new
    @notes = Note.latest
  end

  def create
    @note = Note.new(params.expect(note: [ :text ]))
    if @note.save
      redirect_to root_path, status: :see_other
    else
      @notes = Note.latest
      render :index, status: :unprocessable_content
    end
  end
end
