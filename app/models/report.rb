# == Schema Information
#
# Table name: reports
#
#  id             :bigint           not null, primary key
#  name           :string
#  output_url     :string
#  processed_at   :datetime
#  requester_type :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  requester_id   :integer          not null
#
class Report < ApplicationRecord
  belongs_to :requester, polymorphic: true
  after_create :enqueue_report

  def enqueue_report
    Reports::RunnerJob.perform_later(id: id)
  end
end
