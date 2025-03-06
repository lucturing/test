module Statements
  class TpRehoster
    attr_reader :statement, :url

    def initialize(url:, statement:)
      @url = url
      @statement = statement
    end

    def file_name
      @file_name ||= "#{SecureRandom.hex(8)}-#{statement.account.tp_id}-#{statement.date}.pdf"
    end

    def file_path
      @file_path ||= "#{Rails.root}/tmp/#{file_name}"
    end

    def tmp_file
      return @tmp_file if @tmp_file

      `curl -u #{ENV.fetch('TP_FBO_KEY')}:#{ENV.fetch('TP_FBO_SECRET')} #{url} -o #{file_path}`
      @tmp_file = File.open(file_path)
    end

    def uploader
      @uploader ||=
        SecureFiles::StatementsUploader.new(
          file: tmp_file,
          file_name:
        )
    end

    def process
      return false unless statement.present? && url.present?
      return false unless uploader.process

      statement.update(
        url: file_name
      )
    end
  end
end
