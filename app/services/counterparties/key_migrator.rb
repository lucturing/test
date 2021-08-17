module Counterparties
  class KeyMigrator
    attr_reader :user, :counterparties

    def initialize(user:)
      @user = user
      @counterparties = user.counterparties
    end

    def bank_clients
      @bank_clients ||=
        user.accounts.not_closed.distinct(:bank_client).pluck(:bank_client)
    end

    def process
      counterparties.map do |cp|
        next if cp.external_keys.empty?
        if cp.external_keys.distinct(:client).pluck(:client).sort ==
             bank_clients.sort
          next
        end

        bank_clients.map do |client|
          if cp.external_keys.find_by(
               client: client,
               scope: ExternalKey::DEFAULT_SCOPE
             )
            next
          else
            copy_counterparty(cp)
          end
        end
      end
    end

    def copy_counterparty(cp)
      key_to_query =
        cp.external_keys.find_by(client: 'miser') || cp.external_keys.last
      unless key_to_query
        ErrorLog.create(
          source: cp,
          data: {
            id: cp.id
          },
          location: "#{self.class.name}#copy_counterparty",
          message:
            'Counterparty has no existing external keys to query ach data from'
        )
        return false
      end

      vault_client = Vault::Client.new(context: key_to_query.client)
      data = vault_client.counterparty_api.get(id: key_to_query.token)&.data
      unless data && data.id
        ErrorLog.create(
          source: cp,
          data: {
            id: cp.id
          },
          location: "#{self.class.name}#copy_counterparty",
          message: 'TP didnt respond with data for existing counterparty'
        )
        return false
      end

      #  TODO: Handle wire counterparties as well
      ach_data = OpenStruct.new(data.ach)

      (bank_clients - [key_to_query.client]).map do |client|
        new_client = Vault::Client.new(context: client)
        response = create_counterparty(new_client, cp, ach_data)
        if response && response.id
          cp.external_keys.create!(
            client: client,
            scope: ExternalKey::DEFAULT_SCOPE,
            token: response.id
          )
        else
          return false
          ErrorLog.create(
            source: cp,
            data: {
              id: cp.id
            },
            location: "#{self.class.name}#copy_counterparty",
            message:
              "Could not create new counterparty for #{client} client in TP"
          )
        end
      end
    end

    def create_counterparty(client, cp, ach_data)
      client
        .counterparty_api
        .create(
          payment_method: cp.payment_method,
          name_on_account:
            if cp.name_on_account.present?
              cp.name_on_account
            else
              cp.creator.full_name
            end,
          account_number: ach_data.account_number,
          routing_number: ach_data.routing_number,
          account_type: ach_data.account_type
        )
        &.data
    end
  end
end
