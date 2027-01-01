import { Application } from '@hotwired/stimulus'
import CounterController from './controllers/counter_controller'
import './style.css'

const application = Application.start()
application.register('counter', CounterController)
