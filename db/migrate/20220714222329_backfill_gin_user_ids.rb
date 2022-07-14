class BackfillGinUserIds < ActiveRecord::Migration[6.1]
  def change
    Relationship.update_all('gin_user_ids = user_ids')
  end
end
