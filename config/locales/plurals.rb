# Plural rules for languages whose forms differ between English and other languages.
# Russian: 1 прохождение, 2 прохождения, 5 прохождений. Loaded by config/initializers/i18n_pluralization.rb.
{
  en: {
    i18n: {
      plural: {
        keys: %i[one other],
        rule: ->(count) { count == 1 ? :one : :other }
      }
    }
  },
  pt: {
    i18n: {
      plural: {
        keys: %i[one other],
        rule: ->(count) { count == 1 ? :one : :other }
      }
    }
  },
  it: {
    i18n: {
      plural: {
        keys: %i[one other],
        rule: ->(count) { count == 1 ? :one : :other }
      }
    }
  },
  pl: {
    i18n: {
      plural: {
        keys: %i[one few many other],
        rule: lambda do |count|
          n = count.to_i.abs
          if count != n then :other
          elsif n == 1 then :one
          elsif (2..4).cover?(n % 10) && !(12..14).cover?(n % 100) then :few
          else :many
          end
        end
      }
    }
  },
  fr: {
    i18n: {
      plural: {
        keys: %i[one other],
        rule: ->(count) { count == 0 || count == 1 ? :one : :other }
      }
    }
  },
  ar: {
    i18n: {
      plural: {
        keys: %i[zero one two few many other],
        rule: lambda do |count|
          n = count.to_i.abs
          if count != n then :other
          elsif n.zero? then :zero
          elsif n == 1 then :one
          elsif n == 2 then :two
          elsif (3..10).cover?(n % 100) then :few
          elsif (11..99).cover?(n % 100) then :many
          else :other
          end
        end
      }
    }
  },
  ja: {
    i18n: {
      plural: {
        keys: %i[other],
        rule: ->(_count) { :other }
      }
    }
  },
  zh: {
    i18n: {
      plural: {
        keys: %i[other],
        rule: ->(_count) { :other }
      }
    }
  },
  ko: {
    i18n: {
      plural: {
        keys: %i[other],
        rule: ->(_count) { :other }
      }
    }
  },
  id: {
    i18n: {
      plural: {
        keys: %i[ other ],
        rule: ->(_count) { :other }
      }
    }
  },
  ru: {
    i18n: {
      plural: {
        keys: %i[one few many other],
        rule: lambda do |count|
          n = count.to_i.abs
          if count != n then :other
          elsif n % 10 == 1 && n % 100 != 11 then :one
          elsif (2..4).cover?(n % 10) && !(12..14).cover?(n % 100) then :few
          else :many
          end
        end
      }
    }
  }
}
