virtualenv = .env
python = python3
elastic_compose = docker compose -f docker-compose-elastic.yml --profile filebeat
rita_compose = docker compose -f docker-compose-rita.yml

.PHONY: help
help:
	@echo "Usage: make <target>. See README.md for details."
	@echo "  zeek-output           Create Zeek logs from pcap/"
	@echo "  zeek-zeek2es-import   Import Zeek logs to Elastic with zeek2es"
	@echo "  zeek-json-import      Import Zeek logs to Elastic with Filebeat"
	@echo "  create-capinfos       Run capinfos and tshark on pcap/"
	@echo "  rita-generate-report  Create a RITA report from output/"
	@echo "  rita-open-report      Open the latest RITA report"
	@echo "  es-up, es-down        Start or stop Elastic"
	@echo "  clean, dist-clean     Remove generated files"

$(virtualenv):
	test -d $(virtualenv) || $(python) -m venv $(virtualenv)
	. $(virtualenv)/bin/activate && python -m pip install -U pip

python-requires: $(virtualenv)
	. $(virtualenv)/bin/activate && python -m pip install requests

zeek-interactive-shell:
	docker run -it --rm -v "$$PWD"/pcap:/pcap:ro -v "$$PWD"/output:/output -w /output reuteras/container-zeek /bin/bash

zeek-zeek2es-import: .env python-requires es-up
	. $(virtualenv)/bin/activate && find output -name "*.log" -exec python zeek2es.py {} \;

zeek-output: output pcap clean
	rm -rf output/*
	./bin/run-zeek-pcap-dir.sh

zeek-json-import: output-json
	rm -rf output-json/*
	$(elastic_compose) up -d
	./bin/create_index.sh json
	sleep 30
	./bin/run-zeek-pcap-dir.sh json

create-capinfos: output
	./bin/tshark.sh

output:
	mkdir -p output

output-json:
	mkdir -p output-json

pcap:
	mkdir -p pcap

reports:
	mkdir -p reports

dirs: output output-json pcap reports

rita.yaml:
	./bin/c2.sh

rita-generate-report: rita.yaml reports
	$(rita_compose) run --rm rita import /logs pcaps
	$(rita_compose) run --name pcaps rita html-report
	docker cp "pcaps:/pcaps" reports/$(shell date +"%s")
	docker rm pcaps 2> /dev/null
	$(rita_compose) rm --stop --force db

rita-open-report:
	open reports/$(shell ls -rt reports/ | tail -1)/pcaps/index.html 2> /dev/null || true
	xdg-open reports/$(shell ls -rt reports/ | tail -1)/pcaps/index.html 2> /dev/null || true

image-pull:
	docker pull reuteras/container-zeek || true
	docker pull reuteras/container-alpine-network:latest || true
	$(elastic_compose) pull || true

image-rm:
	$(elastic_compose) down --rmi all || true
	docker rmi reuteras/container-zeek || true
	docker rmi reuteras/container-alpine-network:latest || true

update-zeek2es:
	curl -o zeek2es.py -s https://raw.githubusercontent.com/corelight/zeek2es/master/zeek2es.py && chmod +x zeek2es.py

es-up:
	docker compose -f docker-compose-elastic.yml up -d
	./bin/create_index.sh

es-down:
	$(elastic_compose) down

clean-db:
	$(rita_compose) down --volumes 2> /dev/null || true

clean-pcaps:
	docker stop  pcaps 2> /dev/null || true
	docker rm pcaps 2> /dev/null || true

clean: clean-db clean-pcaps
	rm -rf .env rita.yaml || true

dist-clean: image-rm clean
	rm -rf output output-json reports
