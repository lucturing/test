# == Schema Information
#
# Table name: reports
#
#  id               :bigint           not null, primary key
#  end_date         :date
#  generation_date  :datetime
#  name             :string
#  notify_requester :boolean          default(TRUE)
#  output_url       :string
#  params           :jsonb            not null
#  processed_at     :datetime
#  requester_type   :string
#  start_date       :date
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  requester_id     :integer          not null
#
# Indexes
#
#  index_reports_on_generation_date                  (generation_date)
#  index_reports_on_name                             (name)
#  index_reports_on_requester_type_and_requester_id  (requester_type,requester_id)
#
class Report < ApplicationRecord
  belongs_to :requester, polymorphic: true
  after_create :enqueue_report

  def enqueue_report
    Reports::RunnerJob.perform_later(id: id)
  end

  def notify_eng?
    name == 'topline_health_check_csv'
  end

  def user_facing?
    name == 'user_tx_download'
  end

  def internal_facing?
    !user_facing?
  end
end
