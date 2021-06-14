class BackfillAccountApplicationIds < ActiveRecord::Migration[6.1]
  def change
    AccountApplication.all.map do |a|
      next unless a.users.count == 2
      if a.users.map(&:last_person_application).present?
        a.update(
          person_application_ids:
            a.users.map(&:last_person_application).compact.map(&:id)
        )
      end
    end
  end
end
