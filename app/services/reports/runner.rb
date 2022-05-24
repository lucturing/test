module Reports
  class Runner
    attr_reader :report

    def initialize(report:)
      @report = report
    end

    def process
      handler.process
      if report.processed_at.present? && report.notify_requester && notifier
        notifier.deliver
      end
    end

    def handler
      case report.name
      when 'pmf_survey_csv'
        Reports::Handlers::PmfSurveyCsv.new(report: report)
      when 'user_index_csv'
        Reports::Handlers::UserIndexCsv.new(report: report)
      when 'topline_health_check_csv'
        Reports::Handlers::ToplineHealthCheckCsv.new(report: report)
      when 'fees_csv'
        Reports::Handlers::FeesCsv.new(report: report)
      when 'fraud_research'
        Reports::Handlers::FraudResearch.new(report: report)
      when 'user_tx_download'
        Reports::Handlers::UserTxDownload.new(report: report)
      end
    end

    def notifier
      case report.name
      when 'user_index_csv'
        AdminReportMailer.user_csv_report(report: report)
      when 'user_tx_download'
        UserReportMailer.user_tx_download(report: report)
      end
    end
  end
end
