class AddSamScoreToComments < ActiveRecord::Migration[7.0]
  def change
    add_column :comments, :sam_rating, :string
  end
end
