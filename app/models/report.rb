# == Schema Information
#
# Table name: reports
#
#  id              :bigint           not null, primary key
#  generation_date :datetime
#  name            :string
#  output_url      :string
#  processed_at    :datetime
#  requester_type  :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  requester_id    :integer          not null
#
# Indexes
#
#  index_reports_on_generation_date  (generation_date)
#
class Report < ApplicationRecord
  belongs_to :requester, polymorphic: true
  after_create :enqueue_report

  def enqueue_report
    #Reports::RunnerJob.perform_later(id: id)
    Reports::RunnerJob.set(wait_until: generation_date).perform_later(id: id)
  end
end
