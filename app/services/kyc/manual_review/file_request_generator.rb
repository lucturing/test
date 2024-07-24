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
        if doc_req.folder_id.present? && doc_req.file_request_link.present?
          return true
        end
        return false if new_folder.blank? || file_request.blank?

        doc_req.update(
          folder_id: new_folder.id,
          file_request_link:
            "#{FILE_REQUEST_HOST}/#{file_request.url}".gsub(
              %r{(https?://[\w.]+)//(.+)},
              '\1/\2'
            )
        )
      end

      private

      def new_folder
        @new_folder ||=
          begin
            resp =
              client.box_folder_api.create(
                params: {
                  folder_name:,
                  parent_folder_id: PARENT_FOLDER_ID
                }
              )

            if resp.success?
              resp.data
            else
              ErrorLog.create(
                data: {
                  operation: 'folder creation',
                  response: resp.to_h
                },
                location: self.class.name,
                message: 'Box.com API request failure',
                source: doc_req
              )
              nil
            end
          end
      end

      def file_request
        @file_request ||=
          begin
            resp =
              client.box_file_request_api.create_from_template(
                id: TEMPLATE_REQUEST_ID,
                params: {
                  folder_id: new_folder.id
                }
              )

            if resp.success?
              resp.data
            else
              ErrorLog.create(
                data: {
                  operation: 'file request creation',
                  response: resp.to_h
                },
                location: self.class.name,
                message: 'Box.com API request failure',
                source: doc_req
              )
              nil
            end
          end
      end

      def client
        @client ||= Vault::Client.new(context: nil)
      end

      def folder_name
        timestamp =
          Time.current.in_time_zone('EST').strftime('%Y %b %-d %H:%M %Z')
        if doc_req.companion.present?
          "#{doc_req.companion.legal_name.gsub('/', ' ').gsub('\\',
                                                              '')} - #{timestamp}"
        else
          "#{doc_req.user.name.gsub('/', ' ').gsub('\\', '')} - #{timestamp}"
        end
      end
    end
  end
end
