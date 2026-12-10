CC     ?= gcc
CFLAGS ?= -std=c11 -Wall -Wextra -Wpedantic -O2 -g

all: moniteur_c_cli harnais_c

moniteur_c_cli: moniteur_c_cli.c moniteur.c moniteur.h
	$(CC) $(CFLAGS) -o $@ moniteur_c_cli.c moniteur.c

harnais_c: ../tests/harnais_c.c moniteur.c moniteur.h
	$(CC) $(CFLAGS) -I. -o $@ ../tests/harnais_c.c moniteur.c

clean:
	rm -f moniteur_c_cli harnais_c
