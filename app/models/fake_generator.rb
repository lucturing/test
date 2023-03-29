# == Schema Information
#
# Table name: fake_generators
#
#  id           :bigint           not null, primary key
#  job_data     :jsonb
#  job_type     :string
#  processed_at :datetime
#  result_data  :jsonb
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class FakeGenerator < ApplicationRecord
  def process
    generator =
      Fake::Generators::Team.new(persona: job_data['persona'], opts: job_data)
    generator.process
    update(
      processed_at: Time.current,
      result_data: {
        emails: generator.teams.map(&:members).flatten.map(&:email).uniq,
        errors: generator.errors
      }
    )
  end
end
