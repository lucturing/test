class AddCanaryReviewedToObjects < ActiveRecord::Migration[6.1]
  def change
    add_column :check_deposits, :canary_reviewer_id, :integer
    add_column :check_deposits, :canary_reviewer_type, :integer
    add_index :check_deposits,
              %i[canary_reviewer_id canary_reviewer_type],
              name: 'check_depo_canary_reviewed'

    add_column :transfers, :canary_reviewer_id, :integer
    add_column :transfers, :canary_reviewer_type, :integer
    add_index :transfers,
              %i[canary_reviewer_id canary_reviewer_type],
              name: 'transfers_canary_reviewed'

    add_column :counterparties, :canary_reviewer_id, :integer
    add_column :counterparties, :canary_reviewer_type, :integer
    add_index :counterparties,
              %i[canary_reviewer_id canary_reviewer_type],
              name: 'counterparty_canary_reviewed'
  end
end
