require 'redcarpet'
require 'redcarpet/render_strip'
class AddStrippedBodyToComments < ActiveRecord::Migration[6.0]
  def change
    add_column :comments, :stripped_body, :string
    Comment.all.map do |comment|
      comment.update(
        stripped_body:
          Redcarpet::Markdown.new(Redcarpet::Render::StripDown).render(
            comment.body
          )
      )
    end
  end
end
