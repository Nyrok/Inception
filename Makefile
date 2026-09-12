NAME     := inception
COMPOSE  := docker compose -f srcs/docker-compose.yml
ENV      := srcs/.env
SECRETS  := secrets/db_password.txt secrets/db_root_password.txt secrets/credentials.txt

-include $(ENV)
DATA_PATH ?= /home/hkonte/data

all: up

up: $(ENV) $(SECRETS)
	mkdir -p $(DATA_PATH)/mariadb $(DATA_PATH)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

logs:
	$(COMPOSE) logs -f

ps:
	$(COMPOSE) ps

# Remove containers, images and volumes (data on host is kept).
clean:
	$(COMPOSE) down --rmi all --volumes

# clean + wipe host data.
fclean: clean
	@test -n "$(DATA_PATH)" && test "$(DATA_PATH)" != "/"
	sudo rm -rf $(DATA_PATH)/mariadb $(DATA_PATH)/wordpress

re: fclean all

$(ENV):
	cp srcs/.env.example $(ENV)

# Generate random secrets locally (never committed).
secrets/db_password.txt secrets/db_root_password.txt:
	@mkdir -p $(@D)
	openssl rand -base64 24 | tr -d '/+=' > $@

secrets/credentials.txt:
	@mkdir -p $(@D)
	printf 'WP_ADMIN_PASSWORD=%s\nWP_USER_PASSWORD=%s\n' \
		"$$(openssl rand -base64 24 | tr -d '/+=')" \
		"$$(openssl rand -base64 24 | tr -d '/+=')" > $@

.PHONY: all up down stop start logs ps clean fclean re
