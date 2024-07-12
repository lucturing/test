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
    Reports::RunnerJob.perform_later(id:)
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

  def secure_url(expires_in: nil)
    uploader.get_url_for(output_url, expires_in:)
  end

  def uploader
    @uploader ||=
      case name
      when 'user_tx_download'
        SecureFiles::UserCsvUploader
      else
        SecureFiles::AdminReportUploader
      end
  end

  def handler
    @handler ||=
      case name
      when 'pmf_survey_csv'
        Reports::Handlers::PmfSurveyCsv.new(report: self)
      when 'topline_health_check_csv'
        Reports::Handlers::ToplineHealthCheckCsv.new(report: self)
      when 'fees_csv'
        Reports::Handlers::FeesCsv.new(report: self)
      when 'fraud_research'
        Reports::Handlers::FraudResearch.new(report: self)
      when 'user_tx_download'
        Reports::Handlers::UserTxDownload.new(report: self)
      when Reports::Handlers::ConversationExport::REPORT_NAME
        Reports::Handlers::ConversationExport.new(report: self)
      when Reports::Handlers::QuestionableActivityTxExport::REPORT_NAME
        Reports::Handlers::QuestionableActivityTxExport.new(report: self)
      end
  end

  def notifier
    case name
    when Reports::Handlers::ConversationExport::REPORT_NAME,
      Reports::Handlers::QuestionableActivityTxExport::REPORT_NAME
      AdminReportMailer.report_ready(report: self)
    when 'user_tx_download'
      UserReportMailer.user_tx_download(report: self, account: handler.account)
    end
  end
end
