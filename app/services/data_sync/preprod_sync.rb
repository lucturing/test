module DataSync
  class PreprodSync
    attr_reader :local_account,
                :remote_account,
                :local_primary,
                :local_partner,
                :remote_primary,
                :remote_partner,
                :remote_relationship,
                :local_relationship,
                :counterparty_map,
                :category_map,
                :check_deposit_map,
                :transfer_map,
                :goal_map,
                :trans_map,
                :card_map

    def initialize(local_account_id:, remote_account_id:, key: nil)
      @local_account = Account.find_by(id: local_account_id)
      unless local_account
        raise Exception.new("Local account couldnt be found for #{key}")
      end

      @local_primary = local_account.users.find_by(user_type: 'primary')
      @local_partner = local_account.users.find_by(user_type: 'partner')

      @remote_account = SourceAccount.find_by(id: remote_account_id)
      unless remote_account
        raise Exception.new("Remote account couldnt be found for #{key}")
      end

      remote_user_ids =
        SourceAccountOwnership
          .where(account_id: remote_account.id)
          .pluck(:user_id)
      @remote_primary =
        SourceUser.find_by(id: remote_user_ids, user_type: 'primary')
      @remote_partner =
        SourceUser.find_by(id: remote_user_ids, user_type: 'partner')

      @local_relationship =
        Relationship
          .where(user_ids: [local_primary.id.to_s, local_partner.id.to_s])
          .or(
            Relationship.where(
              user_ids: [local_partner.id.to_s, local_primary.id.to_s]
            )
          )
          .first
      unless local_relationship
        raise Exception.new("Local relationship couldnt be found for #{key}")
      end
      @remote_relationship =
        SourceRelationship
          .where(user_ids: [remote_primary.id.to_s, remote_partner.id.to_s])
          .or(
            SourceRelationship.where(
              user_ids: [remote_partner.id.to_s, remote_primary.id.to_s]
            )
          )
          .first
      unless remote_relationship
        raise Exception.new("Remote relationship couldnt be found for #{key}")
      end

      @counterparty_map = {}
      @category_map = {}
      @goal_map = {}
      @check_deposit_map = {}
      @transfer_map = {}
      @trans_map = {}
      @card_map = {}
    end

    def run
      nuke_old_data
      move_counterparties
      move_goals
      move_check_deposits
      move_categories
      move_category_trackings
      move_cards
      move_transfers
      move_trans
      move_ledger_items
      true
    end

    def nuke_old_data
      user_ids = [local_primary.id, local_partner.id]
      Tran.where(account_id: local_account.id).destroy_all
      TranEvent.where(account_id: local_account.id).destroy_all
      CardEvent.where(card_id: local_account.cards.map(&:id)).destroy_all
      local_account.cards.destroy_all
      Transfer.where(creator_id: user_ids).delete_all
      goals = Goal.where(creator_id: user_ids)
      LedgerItem.where(subaccount_id: goals.pluck(:id)).destroy_all
      goals.destroy_all

      local_primary.counterparties.delete_all
      CheckDeposit.where(creator_id: user_ids).delete_all

      categories = Category.where(relationship_id: local_relationship.id)
      CategoryTracking.where(category_id: categories.pluck(:id))
      categories.delete_all
    end

    def move_counterparties
      [remote_primary, remote_partner].map do |user|
        SourceCounterparty
          .where(creator_id: user.id)
          .where.not(context: 'internal')
          .map do |scp|
            attrs =
              scp
                .attributes
                .symbolize_keys
                .except(:id)
                .merge(
                  creator_id: local_primary.id,
                  plaid_access_token:
                    if scp.plaid_access_token
                      scp.plaid_access_token.gsub('production', 'sandbox')
                    else
                      nil
                    end,
                  linked: false
                )
            cp =
              begin
                Counterparty.create(attrs)
              rescue StandardError,
                     ActiveRecord::RecordNotUnique,
                     PG::UniqueViolation
                nil
              end
            next unless cp.persisted?
            AccessibleCounterparty.create(
              user: local_primary,
              counterparty: cp,
              added_by_id: local_primary
            )
            AccessibleCounterparty.create(
              user: local_partner,
              counterparty: cp,
              added_by_id: local_primary
            )
            counterparty_map["source-#{scp.id}"] = cp.id
          end
      end
    end

    def move_goals
      SourceSubaccount
        .where(account_id: remote_account.id)
        .map do |sg|
          g =
            Goal.create!(
              sg
                .attributes
                .symbolize_keys
                .except(:id)
                .merge(
                  creator_id: local_primary.id,
                  account_id: local_account.id
                )
            )
          goal_map["source-#{sg.id}"] = g.id
        end
    end

    def move_check_deposits
      [remote_primary, remote_partner].map do |user|
        SourceCheckDeposit
          .where(creator_id: user.id)
          .map do |sc|
            attrs =
              sc
                .attributes
                .symbolize_keys
                .except(:id)
                .merge(
                  to_id: local_account.id,
                  to_type: 'Account',
                  account: local_account,
                  tp_id: SecureRandom.hex
                )

            attrs[:creator_id] =
              if attrs[:creator_id] == remote_primary.id
                local_primary.id
              else
                local_partner.id
              end

            c = CheckDeposit.create(attrs)
            check_deposit_map["source-#{sc.id}"] = c.id
          end
      end
    end

    def move_transfers
      SourceTransfer
        .where(account_id: remote_account.id)
        .map do |st|
          attrs = st.attributes.symbolize_keys.except(:id)
          attrs[:idempotency_key] = SecureRandom.hex
          if attrs[:from_type] == 'Counterparty'
            attrs[:from_id] = counterparty_map["source-#{attrs[:from_id]}"]
          elsif attrs[:from_type] == 'Goal'
            attrs[:from_id] = goal_map["source-#{attrs[:from_id]}"]
          elsif attrs[:from_type] == 'Account'
            attrs[:from_id] = local_account.id
          end

          if attrs[:to_type] == 'Counterparty'
            attrs[:to_id] = counterparty_map["source-#{attrs[:to_id]}"]
          elsif attrs[:to_type] == 'Goal'
            attrs[:to_id] = goal_map["source-#{attrs[:to_id]}"]
          elsif attrs[:to_type] == 'Account'
            attrs[:to_id] = local_account.id
          end

          if attrs[:creator_id] == remote_primary.id
            attrs[:creator_id] = local_primary.id
          else
            attrs[:creator_id] = local_partner.id
          end

          begin
            t = Transfer.create!(attrs)
          rescue ActiveRecord::RecordInvalid => e
            if e.message.include?('To must exist') ||
                 e.message.include?('From must exist')
              next
            end
          end
          transfer_map["source-#{st.id}"] = t.id if t
        end
    end

    def move_categories
      SourceCategory
        .where(relationship_id: remote_relationship.id)
        .map do |sc|
          c =
            Category.find_by(
              relationship_id: local_relationship.id,
              name: sc.name
            )
          c =
            Category.create!(
              sc
                .attributes
                .symbolize_keys
                .except(:id)
                .merge(relationship_id: local_relationship.id)
            ) unless c
          category_map["source-#{sc.id}"] = c.id
        end
    end

    def move_category_trackings
      SourceCategoryTracking
        .where(creator_id: [remote_primary.id, remote_partner.id])
        .map do |sct|
          attrs = sct.attributes.symbolize_keys.except(:id)
          attrs[:category_id] = category_map["source-#{attrs[:category_id]}"]
          attrs[:creator_id] =
            if attrs[:creator_id] == remote_primary.id
              local_primary.id
            else
              local_partner.id
            end
          attrs[:last_editor_id] =
            if attrs[:last_editor_id] == remote_primary.id
              local_primary.id
            else
              local_partner.id
            end

          CategoryTracking.create(attrs)
        end
    end

    def move_cards
      [remote_primary, remote_partner].map do |user|
        SourceCard
          .where(user_id: user.id, account_id: remote_account.id)
          .map do |card|
            attrs =
              card
                .attributes
                .symbolize_keys
                .except(:id)
                .merge(tp_id: SecureRandom.hex)
            attrs[:user_id] =
              if attrs[:user_id] == remote_primary.id
                local_primary.id
              else
                local_partner.id
              end
            c = Card.create!(attrs.merge(account_id: local_account.id))
            card_map["source-#{card.id}"] = c.id
          end
      end
    end

    def move_trans
      SourceTran
        .where(account_id: remote_account.id)
        .order(:id)
        .map do |st|
          attrs =
            st
              .attributes
              .symbolize_keys
              .except(:id)
              .merge(account_id: local_account.id)

          if attrs[:transfer_id].present?
            attrs[:transfer_id] = transfer_map["source-#{attrs[:transfer_id]}"]
          end

          if attrs[:check_deposit_id].present?
            attrs[:check_deposit_id] =
              check_deposit_map["source-#{attrs[:check_deposit_id]}"]
          end

          if attrs[:goal_id].present?
            attrs[:goal_id] = goal_map["source-#{attrs[:goal_id]}"]
          end

          if attrs[:card_id].present?
            attrs[:card_id] = card_map["source-#{attrs[:card_id]}"]
          end

          if attrs[:owner_id]
            attrs[:owner_id] =
              if attrs[:owner_id] == remote_primary.id
                local_primary.id
              else
                local_partner.id
              end
          end

          attrs[:category_id] = category_map["source-#{attrs[:category_id]}"]
          t =
            begin
              Tran.create(attrs)
            rescue StandardError
              nil
            end
          next unless t&.persisted?
          trans_map["source-#{st.id}"] = t.id

          SourceTranEvents
            .where(tran_id: st.id)
            .map do |te|
              TranEvent.create(
                te
                  .attributes
                  .symbolize_keys
                  .except(:id)
                  .merge(account_id: local_account.id, tran_id: t.id)
              )
            end
          SourceCardEvents
            .where(tran_id: st.id)
            .map do |ce|
              CardEvent.create(
                ce
                  .attributes
                  .symbolize_keys
                  .except(:id)
                  .merge(card_id: card_map["source-#{ce.card_id}"])
              )
            end
        end
    end

    def move_ledger_items
      SourceSubaccount
        .where(account_id: remote_account.id)
        .pluck(:id)
        .map do |sg_id|
          SourceLedgerItem
            .where(subaccount_id: sg_id)
            .map do |sgli|
              next unless goal_map["source-#{sg_id}"].present?
              attrs = sgli.attributes.symbolize_keys.except(:id)
              if attrs[:source_type] == 'Tran'
                attrs[:source_id] = trans_map["source-#{attrs[:source_id]}"]
              end
              attrs[:subaccount_id] = goal_map["source-#{sg_id}"]
              begin
                LedgerItem.create!(attrs.merge(skip_funding_trigger: true))
              rescue ActiveRecord::RecordInvalid,
                     ActiveModel::UnknownAttributeError => e
                next if e.message.include?('Source must exist')
              end
            end
        end
    end
  end

  class SourceAccount < ::SourceBase
    self.table_name = 'accounts'
  end

  class SourceAccountOwnership < ::SourceBase
    self.table_name = 'account_ownerships'
  end

  class SourceCategoryTracking < ::SourceBase
    self.table_name = 'category_trackings'
  end

  class SourceCategory < ::SourceBase
    self.table_name = 'categories'
  end

  class SourceCheckDeposit < ::SourceBase
    self.table_name = 'check_deposits'
  end

  class SourceCounterparty < ::SourceBase
    self.table_name = 'counterparties'
  end

  class SourceLedgerItem < ::SourceBase
    self.table_name = 'ledger_items'
  end

  class SourceSubaccount < ::SourceBase
    self.inheritance_column = :_type_disabled
    self.table_name = 'subaccounts'
  end

  # fix this
  # class SourceGoal < SourceSubaccount
  #   def self.sti_name
  #     'Goal'
  #   end
  # end

  class SourceRelationship < ::SourceBase
    self.table_name = 'relationships'
  end

  class SourceTran < ::SourceBase
    self.table_name = 'trans'
  end

  class SourceCard < ::SourceBase
    self.table_name = 'cards'
  end

  class SourceTranEvents < ::SourceBase
    self.table_name = 'tran_events'
  end

  class SourcCards < ::SourceBase
    self.table_name = 'cards'
  end

  class SourceCardEvents < ::SourceBase
    self.table_name = 'card_events'
  end

  class SourceTransfer < ::SourceBase
    self.table_name = 'transfers'
  end

  class SourceUser < ::SourceBase
    self.table_name = 'users'
  end
end
