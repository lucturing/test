class BackfillOwnerIds < ActiveRecord::Migration[6.1]
  def change
    AccountOwnership.all.map do |ao|
      ao.update(tp_owner_id: ao.user.tp_person_id) if ao.user
    end
  end
end
