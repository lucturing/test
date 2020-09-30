class MigrateConvoCodes < ActiveRecord::Migration[6.0]
  def change
    change_column :conversations,
                  :code,
                  :string,
                  null: false, default: 'general'
    Conversation.where(helpdesk: true).update_all(code: 'support')
    Conversation.where('subject ilike ?', '%Welcome to Zeta%').update_all(
      code: 'general'
    )
  end
end
