class AddTemplateRelatedColumnsToCardsAndCir < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :template, :string, null: false, default: 'standard'
    add_column :cards, :terminate_after_first_use, :boolean, null: false, default: false
    add_column :card_issue_records, :template, :string, null: false, default: 'standard'
  end
end
