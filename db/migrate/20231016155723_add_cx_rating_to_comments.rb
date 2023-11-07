class AddCxRatingToComments < ActiveRecord::Migration[7.0]
  def change
    add_column :comments, :cx_rating, :integer
  end
end
