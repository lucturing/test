module DocumentationRequests
  class Folder
    class FetchError < StandardError
    end
    attr_reader :folder_id

    def initialize(folder_id:)
      @folder_id = folder_id
    end

    def fetch
      raise ArgumentError, 'Folder ID is missing' if folder_id.blank?

      begin
        retry_count = 0
        response = nil
        while !response&.success?
          if retry_count >= 5
            dr =
              if response&.data && response&.data.respond_to?(:to_h)
                response&.data&.to_h
              else
                response&.data.inspect
              end

            raise(
              FetchError,
              "Box API could not be reached successfully (status #{response.status || 'unknown'}; response #{dr})."
            )
          end

          response =
            Vault::Client.new(context: nil).box_folder_api.get(id: folder_id)
          retry_count += 1
        end
        response
      end
    end
  end
end
