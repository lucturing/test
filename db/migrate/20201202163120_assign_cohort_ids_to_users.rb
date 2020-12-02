class AssignCohortIdsToUsers < ActiveRecord::Migration[6.0]
  def up
    User.distinct(:cohort).pluck(:cohort).compact.map do |name|
      cohort = Cohort.find_by(name: name)
      unless cohort
        cohort = Cohort.create(name: name, active: false, features: [])
      end
      User.where(cohort: name).update_all(cohort_id: cohort.id)
    end
  end

  def down
    true
  end
end
