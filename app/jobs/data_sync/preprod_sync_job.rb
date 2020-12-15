module DataSync
  class PreprodSyncJob < ActiveJob::Base
    queue_as :low

    def perform(local_account_id: nil, remote_account_id: nil, key: nil)
      if ENV['SERVER_ENV'] == 'production'
        raise Exception.new("This can't happen in production")
      end

      if local_account_id && remote_account_id
        PreprodSync.new(
          local_account_id: local_account_id,
          remote_account_id: remote_account_id,
          key: key
        ).run
      else
        [
          {
            key: 'Kevin & Courtney', local_account_id: 202, remote_account_id: 1
          },
          {
            key: 'Jess & Brittany', local_account_id: 204, remote_account_id: 3
          },
          {
            key: 'Aditi & Dalmar', local_account_id: 205, remote_account_id: 2
          },
          {
            key: 'Simon & Christine',
            local_account_id: 203,
            remote_account_id: 5
          }
        ].map do |set|
          PreprodSyncJob.perform_later(
            local_account_id: set[:local_account_id],
            remote_account_id: set[:remote_account_id],
            key: set[:key]
          )
        end
      end
    end
  end
end
