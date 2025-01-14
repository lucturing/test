module Vault
  module Interfaces
    module Treasury
      class TaxDocument < Base
        def generate(account_id:, year:, type: '1099', is_correction: false)
          data = {
            year:,
            type:
          }
          data['is_correction'] = true if is_correction

          client.post(resource: "/account/#{account_id}/tax_document",
                      data:)
        end

        def get(account_id:, id:)
          client.get(
            resource: "/account/#{account_id}/tax_document/#{id}"
          )
        end

        def file(account_id:, id:)
          client.patch(
            resource: "/account/#{account_id}/tax_document/#{id}",
            data: {
              status: 'filing'
            }
          )
        end

        def delete(account_id:, id:)
          client.delete(
            resource: "/account/#{account_id}/tax_document/#{id}"
          )
        end
      end
    end
  end
end
