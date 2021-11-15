module Kyc
  module ManualReview
    class FileRequestGenerator
      TEMPLATE_REQUEST_ID = ENV.fetch('BOX_TEMPLATE_FILE_REQ_ID')
      PARENT_FOLDER_ID = ENV.fetch('BOX_MANUAL_REVIEW_FOLDER_ID')
      FILE_REQUEST_HOST = ENV.fetch('BOX_APP_URL', 'https://app.box.com')

      attr_reader :doc_req

      def initialize(doc_req)
        @doc_req = doc_req
      end

      def process
        doc_req.update(
          folder_id: new_folder.id,
          file_request_link:
            "#{FILE_REQUEST_HOST}/#{file_request.url}".gsub(
              %r{(https?:\/\/[\w\.]+)\/\/(.+)},
              '\1/\2'
            )
        )
      end

      private

      def new_folder
        @new_folder ||=
          client
            .box_folder_api
            .create(
              params: {
                folder_name: folder_name,
                parent_folder_id: PARENT_FOLDER_ID
              }
            )
            .data
      end

      def file_request
        @file_request ||=
          client
            .box_file_request_api
            .create_from_template(
              id: TEMPLATE_REQUEST_ID,
              params: {
                folder_id: new_folder.id
              }
            )
            .data
      end

      def client
        @client ||= Vault::Client.new(context: nil)
      end

      def folder_name
        timestamp =
          Time.current.in_time_zone('EST').strftime('%Y %b %e %H:%m %Z')
        "#{doc_req.user.name} - #{timestamp}"
      end
    end
  end
end
