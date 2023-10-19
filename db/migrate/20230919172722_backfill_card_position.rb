class BackfillCardPosition < ActiveRecord::Migration[7.0]
  def change
  remove_index :cards, [:position, :user_id, :account_id], unique: true
    
   Card.not_canceled.select(
    <<~SQL
    id, 
    user_id, 
    account_id,
    RANK () OVER (
        PARTITION BY user_id, account_id
        ORDER BY id
    ) as pos
    SQL
    ).find_each do |card|
      card.update_column(:position, card.pos)
    end
  end
end
